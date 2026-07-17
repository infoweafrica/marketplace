import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/notifications/presentation/services/notification_service.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/domain/entities/chat_entities.dart';

/// Chat state
class ChatState {
  final List<ChatConversation> conversations;
  final Map<String, List<ChatMessage>> messages;
  final String? activeChatId;
  final bool isLoading;
  final bool isSending;
  final bool isRecording;
  final int recordingSeconds;
  final String? error;

  const ChatState({
    this.conversations = const [],
    this.messages = const {},
    this.activeChatId,
    this.isLoading = false,
    this.isSending = false,
    this.isRecording = false,
    this.recordingSeconds = 0,
    this.error,
  });

  ChatState copyWith({
    List<ChatConversation>? conversations,
    Map<String, List<ChatMessage>>? messages,
    String? activeChatId,
    bool? isLoading,
    bool? isSending,
    bool? isRecording,
    int? recordingSeconds,
    String? error,
    bool clearError = false,
  }) {
    return ChatState(
      conversations: conversations ?? this.conversations,
      messages: messages ?? this.messages,
      activeChatId: activeChatId ?? this.activeChatId,
      isLoading: isLoading ?? this.isLoading,
      isSending: isSending ?? this.isSending,
      isRecording: isRecording ?? this.isRecording,
      recordingSeconds: recordingSeconds ?? this.recordingSeconds,
      error: clearError ? null : (error ?? this.error),
    );
  }

  List<ChatMessage> get currentMessages =>
      activeChatId != null ? messages[activeChatId] ?? [] : [];

  ChatConversation? get currentChat => activeChatId != null
      ? conversations.where((c) => c.id == activeChatId).firstOrNull
      : null;

  int get totalUnread {
    int count = 0;
    for (final c in conversations) {
      count += c.buyerUnread + c.sellerUnread;
    }
    return count;
  }
}

class ChatNotifier extends StateNotifier<ChatState> {
  final String currentUserId;
  final SupabaseDatabaseDataSource _dataSource;
  final NotificationService _notificationService;
  Timer? _recordingTimer;

  ChatNotifier({
    required this.currentUserId,
    required SupabaseDatabaseDataSource dataSource,
    required NotificationService notificationService,
  }) : _dataSource = dataSource,
       _notificationService = notificationService,
       super(const ChatState());

  /// Get the recipient user ID from the current active chat
  String? _getRecipientId() {
    final chat = state.currentChat;
    if (chat == null) return null;
    return chat.buyerId == currentUserId ? chat.sellerId : chat.buyerId;
  }

  /// Send an in-app notification + Supabase record to the recipient
  Future<void> _notifyRecipient(
    String title,
    String body, {
    String? actionId,
  }) async {
    final recipientId = _getRecipientId();
    if (recipientId == null) return;
    await _notificationService.send(
      userId: recipientId,
      title: title,
      body: body,
      type: 'chat',
      category: 'chat',
      actionId: actionId ?? state.activeChatId,
      actionType: 'chat',
    );
  }

  Future<void> loadConversations() async {
    state = state.copyWith(isLoading: true);

    try {
      final rawConversations = await _dataSource.fetch(
        'chat_conversations',
        filters: {'participant_ids': 'cs.{$currentUserId}'},
        orderBy: 'updated_at.desc',
        limit: 50,
      );

      final conversations = rawConversations.map((json) {
        return ChatConversation(
          id: json['id'] as String,
          productId: json['product_id'] as String? ?? '',
          productName: json['product_name'] as String? ?? '',
          productImage: json['product_image'] as String?,
          buyerId: json['buyer_id'] as String,
          buyerName: json['buyer_name'] as String? ?? '',
          sellerId: json['seller_id'] as String,
          sellerName: json['seller_name'] as String? ?? '',
          lastMessage: json['last_message'] as String? ?? '',
          lastMessageAt: json['last_message_at'] != null
              ? (DateTime.tryParse(json['last_message_at'] as String) ??
                    DateTime.now())
              : DateTime.now(),
          buyerUnread: (json['buyer_unread'] as num?)?.toInt() ?? 0,
          sellerUnread: (json['seller_unread'] as num?)?.toInt() ?? 0,
          isActive: (json['is_active'] as bool?) ?? true,
          createdAt: json['created_at'] != null
              ? (DateTime.tryParse(json['created_at'] as String) ??
                    DateTime.now())
              : DateTime.now(),
        );
      }).toList();

      state = state.copyWith(conversations: conversations, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: userFacingMessage(e));
    }
  }

  Future<void> loadMessages(String chatId) async {
    try {
      final rawMessages = await _dataSource.fetch(
        'chat_messages',
        filters: {'chat_id': 'eq.$chatId'},
        orderBy: 'created_at.asc',
        limit: 100,
      );

      final messages = rawMessages.map((json) {
        return ChatMessage(
          id: json['id'] as String,
          chatId: json['chat_id'] as String,
          senderId: json['sender_id'] as String,
          senderName: json['sender_name'] as String? ?? '',
          messageType: _parseMessageType(json['message_type'] as String?),
          textContent: json['text_content'] as String?,
          voiceUrl: json['voice_url'] as String?,
          voiceDurationSeconds: (json['voice_duration_seconds'] as num?)
              ?.toInt(),
          voiceTranscription: json['voice_transcription'] as String?,
          imageUrl: json['image_url'] as String?,
          priceOffer: (json['price_offer'] as num?)?.toDouble(),
          locationData: json['location_data'] as Map<String, dynamic>?,
          isRead: (json['is_read'] as bool?) ?? false,
          createdAt: json['created_at'] != null
              ? DateTime.parse(json['created_at'] as String)
              : DateTime.now(),
        );
      }).toList();

      state = state.copyWith(messages: {...state.messages, chatId: messages});
    } catch (e) {
      state = state.copyWith(error: userFacingMessage(e));
    }
  }

  MessageType _parseMessageType(String? type) {
    switch (type) {
      case 'voice':
        return MessageType.voice;
      case 'image':
        return MessageType.image;
      case 'price_offer':
        return MessageType.priceOffer;
      case 'location':
        return MessageType.location;
      default:
        return MessageType.text;
    }
  }

  void setActiveChat(String chatId) {
    state = state.copyWith(activeChatId: chatId);
    // Lazy-load messages if not already loaded
    if (!state.messages.containsKey(chatId)) {
      loadMessages(chatId);
    }
    // Mark messages as read
    final chatMessages = state.messages[chatId];
    if (chatMessages != null) {
      final updated = chatMessages.map((m) {
        if (m.senderId != currentUserId && !m.isRead) {
          return ChatMessage(
            id: m.id,
            chatId: m.chatId,
            senderId: m.senderId,
            senderName: m.senderName,
            messageType: m.messageType,
            textContent: m.textContent,
            voiceUrl: m.voiceUrl,
            voiceDurationSeconds: m.voiceDurationSeconds,
            voiceTranscription: m.voiceTranscription,
            imageUrl: m.imageUrl,
            priceOffer: m.priceOffer,
            locationData: m.locationData,
            isRead: true,
            createdAt: m.createdAt,
          );
        }
        return m;
      }).toList();
      state = state.copyWith(messages: {...state.messages, chatId: updated});
    }
  }

  Future<void> sendTextMessage(String text) async {
    if (state.activeChatId == null || text.trim().isEmpty) return;
    state = state.copyWith(isSending: true);

    try {
      final now = DateTime.now();
      final payload = {
        'chat_id': state.activeChatId,
        'sender_id': currentUserId,
        'sender_name': 'You',
        'message_type': 'text',
        'text_content': text.trim(),
        'is_read': false,
        'created_at': now.toIso8601String(),
      };

      final result = await _dataSource.insert('chat_messages', payload);

      final message = ChatMessage(
        id: result['id'] as String,
        chatId: state.activeChatId!,
        senderId: currentUserId,
        senderName: 'You',
        messageType: MessageType.text,
        textContent: text.trim(),
        createdAt: now,
      );

      final updated = <ChatMessage>[
        ...(state.messages[state.activeChatId] ?? []),
        message,
      ];
      state = state.copyWith(
        messages: {...state.messages, state.activeChatId!: updated},
        isSending: false,
      );

      // Update conversation last_message
      await _dataSource.update('chat_conversations', state.activeChatId!, {
        'last_message': text.trim(),
        'updated_at': now.toIso8601String(),
      });

      // Notify recipient
      _notifyRecipient('New message', text.trim());
    } catch (e) {
      state = state.copyWith(isSending: false, error: userFacingMessage(e));
    }
  }

  Future<void> sendVoiceNote({
    required int durationSeconds,
    required String transcription,
  }) async {
    if (state.activeChatId == null) return;
    state = state.copyWith(isSending: true);

    try {
      final now = DateTime.now();
      final payload = {
        'chat_id': state.activeChatId,
        'sender_id': currentUserId,
        'sender_name': 'You',
        'message_type': 'voice',
        'voice_url': '',
        'voice_duration_seconds': durationSeconds,
        'voice_transcription': transcription,
        'is_read': false,
        'created_at': now.toIso8601String(),
      };

      final result = await _dataSource.insert('chat_messages', payload);

      final message = ChatMessage(
        id: result['id'] as String,
        chatId: state.activeChatId!,
        senderId: currentUserId,
        senderName: 'You',
        messageType: MessageType.voice,
        voiceUrl: '',
        voiceDurationSeconds: durationSeconds,
        voiceTranscription: transcription,
        createdAt: now,
      );

      final updated = <ChatMessage>[
        ...(state.messages[state.activeChatId] ?? []),
        message,
      ];
      state = state.copyWith(
        messages: {...state.messages, state.activeChatId!: updated},
        isSending: false,
      );

      await _dataSource.update('chat_conversations', state.activeChatId!, {
        'last_message': '\u{1F3A4} Voice note $durationSeconds',
        'updated_at': now.toIso8601String(),
      });

      // Notify recipient
      _notifyRecipient(
        'Voice message',
        '\u{1F3A4} Voice note ($durationSeconds sec)',
      );
    } catch (e) {
      state = state.copyWith(isSending: false, error: userFacingMessage(e));
    }
  }

  Future<void> sendPriceOffer(double amount) async {
    if (state.activeChatId == null) return;
    state = state.copyWith(isSending: true);

    try {
      final now = DateTime.now();
      final payload = {
        'chat_id': state.activeChatId,
        'sender_id': currentUserId,
        'sender_name': 'You',
        'message_type': 'price_offer',
        'price_offer': amount,
        'text_content': 'Offer: MWK ${amount.toStringAsFixed(0)}',
        'is_read': false,
        'created_at': now.toIso8601String(),
      };

      final result = await _dataSource.insert('chat_messages', payload);

      final message = ChatMessage(
        id: result['id'] as String,
        chatId: state.activeChatId!,
        senderId: currentUserId,
        senderName: 'You',
        messageType: MessageType.priceOffer,
        priceOffer: amount,
        textContent: 'Offer: MWK ${amount.toStringAsFixed(0)}',
        createdAt: now,
      );

      final updated = <ChatMessage>[
        ...(state.messages[state.activeChatId] ?? []),
        message,
      ];
      state = state.copyWith(
        messages: {...state.messages, state.activeChatId!: updated},
        isSending: false,
      );

      await _dataSource.update('chat_conversations', state.activeChatId!, {
        'last_message': 'Offer: MWK ${amount.toStringAsFixed(0)}',
        'updated_at': now.toIso8601String(),
      });

      // Notify recipient
      _notifyRecipient(
        'Price offer',
        'MWK ${amount.toStringAsFixed(0)} offered',
      );
    } catch (e) {
      state = state.copyWith(isSending: false, error: userFacingMessage(e));
    }
  }

  void startRecording() {
    state = state.copyWith(isRecording: true, recordingSeconds: 0);
    _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (state.isRecording) {
        final newSeconds = state.recordingSeconds + 1;
        if (newSeconds >= 120) {
          stopRecording();
        } else {
          state = state.copyWith(recordingSeconds: newSeconds);
        }
      }
    });
  }

  Future<void> stopRecording() async {
    _recordingTimer?.cancel();
    final duration = state.recordingSeconds;
    state = state.copyWith(isRecording: false, recordingSeconds: 0);
    if (duration > 0) {
      await sendVoiceNote(
        durationSeconds: duration,
        transcription: 'Voice note ($duration seconds)',
      );
    }
  }

  void cancelRecording() {
    _recordingTimer?.cancel();
    state = state.copyWith(isRecording: false, recordingSeconds: 0);
  }

  Future<void> sendLocation(double lat, double lng, String label) async {
    if (state.activeChatId == null) return;

    try {
      final now = DateTime.now();
      final locationData = {'latitude': lat, 'longitude': lng, 'label': label};

      final payload = {
        'chat_id': state.activeChatId,
        'sender_id': currentUserId,
        'sender_name': 'You',
        'message_type': 'location',
        'text_content': label,
        'location_data': locationData,
        'is_read': false,
        'created_at': now.toIso8601String(),
      };

      final result = await _dataSource.insert('chat_messages', payload);

      final message = ChatMessage(
        id: result['id'] as String,
        chatId: state.activeChatId!,
        senderId: currentUserId,
        senderName: 'You',
        messageType: MessageType.location,
        textContent: label,
        locationData: locationData,
        createdAt: now,
      );

      final updated = <ChatMessage>[
        ...(state.messages[state.activeChatId] ?? []),
        message,
      ];
      state = state.copyWith(
        messages: {...state.messages, state.activeChatId!: updated},
      );

      await _dataSource.update('chat_conversations', state.activeChatId!, {
        'last_message': '\u{1F4CD} $label',
        'updated_at': now.toIso8601String(),
      });

      // Notify recipient
      _notifyRecipient('Location shared', '\u{1F4CD} $label');
    } catch (e) {
      state = state.copyWith(error: userFacingMessage(e));
    }
  }

  @override
  void dispose() {
    _recordingTimer?.cancel();
    super.dispose();
  }
}

final chatNotifierProvider = StateNotifierProvider.autoDispose
    .family<ChatNotifier, ChatState, String>((ref, userId) {
      final dataSource = ref.watch(supabaseDatabaseDataSourceProvider);
      final notificationService = ref.watch(notificationServiceProvider);
      return ChatNotifier(
        currentUserId: userId,
        dataSource: dataSource,
        notificationService: notificationService,
      );
    });
