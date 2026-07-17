import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/conversation.dart';

class ChatRepositoryImpl {
  final SupabaseDatabaseDataSource _db;

  ChatRepositoryImpl(this._db);

  static const _convTable = 'chat_conversations';
  static const _msgTable = 'chat_messages';

  /// Count of chat conversations started on a specific product (inquiry count)
  Future<int> getInquiryCount(String productId) async {
    try {
      return await _db.count(_convTable, filters: {'product_id': 'eq.$productId'});
    } catch (_) {
      return 0;
    }
  }

  // ═══════════════════════════════════════════════════════════════
  // Conversations
  // ═══════════════════════════════════════════════════════════════

  Future<List<Conversation>> getUserConversations(String userId) async {
    try {
      final rows = await _db.fetch(
        _convTable,
        filters: {'or': '(buyer_id.eq.$userId,seller_id.eq.$userId)'},
        orderBy: 'updated_at.desc',
        limit: 50,
      );
      return rows.map((r) => Conversation.fromJson(r)).toList();
    } catch (e) {
      // Fallback: try fetching as buyer, then as seller separately
      final buyerRows = await _db.fetch(
        _convTable,
        filters: {'buyer_id': 'eq.$userId'},
        orderBy: 'updated_at.desc',
        limit: 50,
      );
      return buyerRows.map((r) => Conversation.fromJson(r)).toList();
    }
  }

  /// Security check: verifies user is participant in conversation
  Future<bool> isParticipant(String userId, String conversationId) async {
    final conv = await _db.fetchOne(_convTable, conversationId);
    if (conv == null) return false;
    final c = Conversation.fromJson(conv);
    return c.buyerId == userId || c.sellerId == userId;
  }

  Future<Conversation?> findConversation({
    required String buyerId,
    required String sellerId,
    required String productId,
  }) async {
    try {
      final rows = await _db.fetch(
        _convTable,
        filters: {
          'buyer_id': 'eq.$buyerId',
          'seller_id': 'eq.$sellerId',
          'product_id': 'eq.$productId',
        },
        limit: 1,
      );
      if (rows.isEmpty) return null;
      return Conversation.fromJson(rows.first);
    } catch (_) {
      return null; // Table may not exist yet
    }
  }

  Future<Conversation> createConversation({
    required String buyerId,
    required String sellerId,
    required String productId,
    String productTitle = '',
    String productImage = '',
    double productPrice = 0,
    String productCurrency = 'MWK',
  }) async {
    final row = await _db.insert(_convTable, {
      'buyer_id': buyerId,
      'seller_id': sellerId,
      'product_id': productId,
      'product_name': productTitle,
      'product_image': productImage,
      'last_message': '',
      'updated_at': DateTime.now().toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    });
    return Conversation.fromJson(row);
  }

  Future<Conversation?> getOrCreateConversation({
    required String buyerId,
    required String sellerId,
    required String productId,
    String productTitle = '',
    String productImage = '',
    double productPrice = 0,
    String productCurrency = 'MWK',
  }) async {
    final existing = await findConversation(
      buyerId: buyerId,
      sellerId: sellerId,
      productId: productId,
    );
    if (existing != null) return existing;
    final conv = await createConversation(
      buyerId: buyerId,
      sellerId: sellerId,
      productId: productId,
      productTitle: productTitle,
      productImage: productImage,
      productPrice: productPrice,
      productCurrency: productCurrency,
    );
    // Send automatic first message with product context
    try {
      await sendMessage(
        conversationId: conv.id,
        senderId: buyerId,
        receiverId: sellerId,
        message: 'Hi, I\'m interested in this item: $productTitle',
      );
    } catch (_) {
      // Non-critical: auto-message may fail but conversation was created
    }
    return conv;
  }

  Future<void> updateLastMessage(String conversationId, String message) async {
    await _db.update(_convTable, conversationId, {
      'last_message': message,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // Messages
  // ═══════════════════════════════════════════════════════════════

  Future<List<ChatMessage>> getMessages(
    String conversationId, {
    int limit = 50,
  }) async {
    try {
      final rows = await _db.fetch(
        _msgTable,
        filters: {'chat_id': 'eq.$conversationId'},
        orderBy: 'created_at.asc',
        limit: limit,
      );
      return rows.map((r) => ChatMessage.fromJson(r)).toList();
    } catch (e) {
      return []; // Return empty if table doesn't exist
    }
  }

  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String senderId,
    required String receiverId,
    required String message,
  }) async {
    final row = await _db.insert(_msgTable, {
      'chat_id': conversationId,
      'sender_id': senderId,
      'receiver_id': receiverId,
      'text_content': message,
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
    await updateLastMessage(conversationId, message);
    // Increment receiver's unread count
    await _incrementUnread(conversationId, receiverId);
    return ChatMessage.fromJson(row);
  }

  // ═══════════════════════════════════════════════════════════════
  // Read receipts
  // ═══════════════════════════════════════════════════════════════

  Future<void> markMessagesRead(String conversationId, String userId) async {
    // We use a simple approach: mark messages as read where receiver is the current user
    // Since Supabase REST doesn't support bulk updates easily, we update the conversation unread count
    final conv = await _db.fetchOne(_convTable, conversationId);
    if (conv == null) return;
    final c = Conversation.fromJson(conv);

    if (c.buyerId == userId) {
      await _db.update(_convTable, conversationId, {
        'buyer_unread': 0,
        'updated_at': DateTime.now().toIso8601String(),
      });
    } else if (c.sellerId == userId) {
      await _db.update(_convTable, conversationId, {
        'seller_unread': 0,
        'updated_at': DateTime.now().toIso8601String(),
      });
    }
  }

  Future<void> _incrementUnread(
    String conversationId,
    String receiverId,
  ) async {
    final conv = await _db.fetchOne(_convTable, conversationId);
    if (conv == null) return;
    final c = Conversation.fromJson(conv);
    if (c.buyerId == receiverId) {
      await _db.update(_convTable, conversationId, {
        'buyer_unread': c.buyerUnread + 1,
      });
    } else if (c.sellerId == receiverId) {
      await _db.update(_convTable, conversationId, {
        'seller_unread': c.sellerUnread + 1,
      });
    }
  }

  Future<int> getUnreadCount(String userId) async {
    final conversations = await getUserConversations(userId);
    int total = 0;
    for (final c in conversations) {
      total += userId == c.buyerId ? c.buyerUnread : c.sellerUnread;
    }
    return total;
  }
}
