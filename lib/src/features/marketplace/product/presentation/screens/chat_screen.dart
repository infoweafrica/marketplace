import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/chat/domain/entities/conversation.dart';
import 'package:weafrica_marketplace/src/features/marketplace/chat/presentation/providers/chat_provider.dart';
import 'package:weafrica_marketplace/src/theme.dart';

/// Chat list — shows all conversations for the current user
class ChatListScreen extends ConsumerStatefulWidget {
  const ChatListScreen({super.key});
  @override ConsumerState<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends ConsumerState<ChatListScreen> {
  int _unreadTotal = 0;

  @override
  void initState() {
    super.initState();
    _calcUnread();
  }

  Future<void> _calcUnread() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      final count = await ref.read(chatRepositoryProvider).getUnreadCount(user.uid);
      if (mounted) setState(() => _unreadTotal = count);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final conversationsAsync = ref.watch(userConversationsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: Row(mainAxisSize: MainAxisSize.min, children: [
          const Text('Messages', style: TextStyle(fontWeight: FontWeight.w700)),
          if (_unreadTotal > 0) ...[
            const SizedBox(width: 8),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(10)), child: Text('$_unreadTotal', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700))),
          ],
        ]),
      ),
      body: conversationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Padding(padding: const EdgeInsets.all(16), child: Text('Failed to load messages: $err', textAlign: TextAlign.center))),
        data: (conversations) {
          if (conversations.isEmpty) {
            return const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('No conversations yet.\nStart by contacting a seller from a product.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 15))));
          }
          return RefreshIndicator(
            onRefresh: () async { ref.invalidate(userConversationsProvider); await _calcUnread(); },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: conversations.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final conv = conversations[i];
                final user = ref.read(currentUserProvider);
                final isMe = user?.uid == conv.buyerId;
                final unreadCount = isMe ? conv.buyerUnread : conv.sellerUnread;
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(radius: 24, backgroundColor: WeAfricaTheme.accent.withValues(alpha: 0.15), child: const Icon(Icons.person, color: WeAfricaTheme.accent)),
                    title: Text(conv.productTitle.isNotEmpty ? conv.productTitle : 'Product chat', style: TextStyle(fontWeight: unreadCount > 0 ? FontWeight.w800 : FontWeight.w600, fontSize: 14)),
                    subtitle: Text(conv.lastMessage.isNotEmpty ? conv.lastMessage : 'No messages yet', maxLines: 1, overflow: TextOverflow.ellipsis),
                    trailing: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(_formatTime(conv.lastMessageAt), style: const TextStyle(fontSize: 11, color: Colors.grey)),
                      if (unreadCount > 0) ...[const SizedBox(height: 4), Container(padding: const EdgeInsets.all(6), decoration: const BoxDecoration(color: WeAfricaTheme.accent, shape: BoxShape.circle), child: Text('$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)))],
                    ]),
                    onTap: () => context.push('/chat/${conv.id}'),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '';
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'now';
  }
}

/// Chat detail — shows messages for a single private conversation
class ChatScreen extends ConsumerStatefulWidget {
  final String chatId;
  const ChatScreen({super.key, required this.chatId});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _msgCtrl = TextEditingController();
  Timer? _pollTimer;
  Conversation? _conversation;

  @override
  void initState() {
    super.initState();
    _loadConversation();
    _markAsRead();
    // Poll for realtime updates every 2 seconds
    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (mounted) ref.invalidate(conversationMessagesProvider(widget.chatId));
    });
  }

  Future<void> _loadConversation() async {
    final conversations = ref.read(userConversationsProvider).valueOrNull ?? [];
    if (mounted) {
      setState(() {
        _conversation = conversations.where((c) => c.id == widget.chatId).firstOrNull;
      });
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _markAsRead() async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      await ref.read(chatRepositoryProvider).markMessagesRead(widget.chatId, user.uid);
      ref.invalidate(userConversationsProvider);
    } catch (_) {}
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    // Check access
    final isParticipant = await ref.read(chatRepositoryProvider).isParticipant(user.uid, widget.chatId);
    if (!isParticipant) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Conversation not found'), backgroundColor: Colors.red));
      return;
    }

    final conversations = ref.read(userConversationsProvider).valueOrNull ?? [];
    final conv = conversations.where((c) => c.id == widget.chatId).firstOrNull;
    if (conv == null) return;
    final receiverId = conv.buyerId == user.uid ? conv.sellerId : conv.buyerId;

    try {
      await ref.read(chatRepositoryProvider).sendMessage(
        conversationId: widget.chatId,
        senderId: user.uid,
        receiverId: receiverId,
        message: text,
      );
      _msgCtrl.clear();
      ref.invalidate(conversationMessagesProvider(widget.chatId));
      ref.invalidate(userConversationsProvider);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to send: $e'), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync = ref.watch(conversationMessagesProvider(widget.chatId));
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop()), title: const Text('Chat', style: TextStyle(fontWeight: FontWeight.w600))),
      body: Column(children: [
        // ── Product Card Header ──
        if (_conversation != null && _conversation!.productTitle.isNotEmpty)
          _buildProductHeader(context),

        Expanded(
          child: messagesAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, __) => const Center(child: Text('Conversation not found', style: TextStyle(color: Colors.grey))),
            data: (messages) {
              if (messages.isEmpty) return const Center(child: Text('No messages yet. Say hello!', style: TextStyle(color: Colors.grey)));
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (_, i) {
                  final msg = messages[i];
                  final isMe = msg.senderId == user?.uid;
                  return Align(
                    alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                      decoration: BoxDecoration(color: isMe ? WeAfricaTheme.accent : Colors.white, borderRadius: BorderRadius.circular(16)),
                      child: Text(msg.message, style: TextStyle(color: isMe ? const Color(0xFF0F172A) : const Color(0xFF333333), fontSize: 14)),
                    ),
                  );
                },
              );
            },
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8)]),
          child: SafeArea(child: Row(children: [
            Expanded(child: TextField(controller: _msgCtrl, decoration: InputDecoration(hintText: 'Type a message...', filled: true, fillColor: const Color(0xFFF3F3F1), border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)), onSubmitted: (_) => _sendMessage())),
            const SizedBox(width: 8),
            Container(decoration: BoxDecoration(color: WeAfricaTheme.accent, borderRadius: BorderRadius.circular(24)), child: IconButton(icon: const Icon(Icons.send_rounded, color: Color(0xFF0F172A), size: 20), onPressed: _sendMessage)),
          ])),
        ),
      ]),
    );
  }

  Widget _buildProductHeader(BuildContext context) {
    final conv = _conversation!;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E5E5)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 4)],
      ),
      child: InkWell(
        onTap: () => context.push('/product/${conv.productId}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              // Product image
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: conv.productImage.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: conv.productImage,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          width: 48,
                          height: 48,
                          color: Colors.grey.shade200,
                          child: const Icon(Icons.image, size: 20, color: Colors.grey),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          width: 48,
                          height: 48,
                          color: const Color(0xFFE8F0E4),
                          child: const Icon(Icons.image, size: 20, color: Color(0xFFA0B89A)),
                        ),
                      )
                    : Container(
                        width: 48,
                        height: 48,
                        color: const Color(0xFFE8F0E4),
                        child: const Icon(Icons.shopping_bag, size: 20, color: Color(0xFFA0B89A)),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conv.productTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      CurrencyFormatter.format(conv.productPrice, conv.productCurrency),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: WeAfricaTheme.accent,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}