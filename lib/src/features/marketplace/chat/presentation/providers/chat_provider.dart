import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import '../../data/repositories/chat_repository_impl.dart';
import '../../domain/entities/conversation.dart';

final chatRepositoryProvider = Provider<ChatRepositoryImpl>((ref) {
  final db = ref.watch(supabaseDatabaseDataSourceProvider);
  return ChatRepositoryImpl(db);
});

/// List of conversations for the current user
final userConversationsProvider = FutureProvider<List<Conversation>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  try {
    return ref.read(chatRepositoryProvider).getUserConversations(user.uid);
  } catch (_) {
    // Tables may not exist yet — return empty gracefully
    return [];
  }
});

/// Messages for a specific conversation
final conversationMessagesProvider = FutureProvider.family<List<ChatMessage>, String>((ref, conversationId) {
  try {
    return ref.read(chatRepositoryProvider).getMessages(conversationId);
  } catch (_) {
    return [];
  }
});

/// Get or create a conversation for a specific product + seller
final getOrCreateConversationProvider = FutureProvider.family<Conversation?, Map<String, String>>((ref, params) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  final buyerId = user.uid;
  final sellerId = params['sellerId']!;
  final productId = params['productId']!;
  return ref.read(chatRepositoryProvider).getOrCreateConversation(
    buyerId: buyerId,
    sellerId: sellerId,
    productId: productId,
  );
});