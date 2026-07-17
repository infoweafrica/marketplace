class Conversation {
  final String id;
  final String productId;
  final String buyerId;
  final String sellerId;
  final String lastMessage;
  final DateTime? lastMessageAt;
  final int buyerUnread;
  final int sellerUnread;
  final String productTitle;
  final String productImage;
  final double productPrice;
  final String productCurrency;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Conversation({
    required this.id,
    this.productId = '',
    this.buyerId = '',
    this.sellerId = '',
    this.lastMessage = '',
    this.lastMessageAt,
    this.buyerUnread = 0,
    this.sellerUnread = 0,
    this.productTitle = '',
    this.productImage = '',
    this.productPrice = 0,
    this.productCurrency = 'MWK',
    required this.createdAt,
    required this.updatedAt,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: json['id']?.toString() ?? '',
      productId: json['product_id']?.toString() ?? '',
      buyerId: json['buyer_id']?.toString() ?? '',
      sellerId: json['seller_id']?.toString() ?? '',
      lastMessage: json['last_message']?.toString() ?? '',
      lastMessageAt: json['last_message_at'] != null ? DateTime.tryParse(json['last_message_at'].toString()) : null,
      buyerUnread: (json['buyer_unread'] as num?)?.toInt() ?? 0,
      sellerUnread: (json['seller_unread'] as num?)?.toInt() ?? 0,
      productTitle: json['product_title']?.toString() ?? '',
      productImage: json['product_image']?.toString() ?? '',
      productPrice: (json['product_price'] as num?)?.toDouble() ?? 0,
      productCurrency: json['product_currency']?.toString() ?? 'MWK',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now() : DateTime.now(),
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'].toString()) ?? DateTime.now() : DateTime.now(),
    );
  }
}

class ChatMessage {
  final String id;
  final String conversationId;
  final String senderId;
  final String receiverId;
  final String message;
  final bool isRead;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    this.conversationId = '',
    this.senderId = '',
    this.receiverId = '',
    this.message = '',
    this.isRead = false,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversation_id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      receiverId: json['receiver_id']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      isRead: json['is_read'] == true || json['is_read'] == 'true',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now() : DateTime.now(),
    );
  }
}