import 'package:equatable/equatable.dart';

/// Chat conversation entity
class ChatConversation extends Equatable {
  final String id;
  final String productId;
  final String productName;
  final String? productImage;
  final String buyerId;
  final String buyerName;
  final String sellerId;
  final String sellerName;
  final String lastMessage;
  final DateTime lastMessageAt;
  final int buyerUnread;
  final int sellerUnread;
  final bool isActive;
  final DateTime createdAt;

  const ChatConversation({
    required this.id,
    required this.productId,
    this.productName = '',
    this.productImage,
    required this.buyerId,
    this.buyerName = '',
    required this.sellerId,
    this.sellerName = '',
    this.lastMessage = '',
    required this.lastMessageAt,
    this.buyerUnread = 0,
    this.sellerUnread = 0,
    this.isActive = true,
    required this.createdAt,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    return ChatConversation(
      id: json['id']?.toString() ?? '',
      productId: json['product_id']?.toString() ?? '',
      productName: json['product_name']?.toString() ?? '',
      productImage: json['product_image']?.toString(),
      buyerId: json['buyer_id']?.toString() ?? '',
      buyerName: json['buyer_name']?.toString() ?? '',
      sellerId: json['seller_id']?.toString() ?? '',
      sellerName: json['seller_name']?.toString() ?? '',
      lastMessage: json['last_message']?.toString() ?? '',
      lastMessageAt:
          DateTime.tryParse(json['updated_at']?.toString() ?? '') ??
          DateTime.now(),
      buyerUnread: (json['buyer_unread'] as num?)?.toInt() ?? 0,
      sellerUnread: (json['seller_unread'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool? ?? true,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
    id,
    productId,
    buyerId,
    sellerId,
    lastMessageAt,
    isActive,
  ];
}

/// Chat message entity
class ChatMessage extends Equatable {
  final String id;
  final String chatId;
  final String senderId;
  final String senderName;
  final String? senderPhotoUrl;
  final MessageType messageType;
  final String? textContent;
  final String? voiceUrl;
  final int? voiceDurationSeconds;
  final String? voiceTranscription;
  final String? imageUrl;
  final double? priceOffer;
  final Map<String, dynamic>? locationData;
  final bool isRead;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    this.senderName = '',
    this.senderPhotoUrl,
    this.messageType = MessageType.text,
    this.textContent,
    this.voiceUrl,
    this.voiceDurationSeconds,
    this.voiceTranscription,
    this.imageUrl,
    this.priceOffer,
    this.locationData,
    this.isRead = false,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id']?.toString() ?? '',
      chatId: json['chat_id']?.toString() ?? '',
      senderId: json['sender_id']?.toString() ?? '',
      senderName: json['sender_name']?.toString() ?? '',
      messageType: MessageTypeExtension.fromString(
        json['message_type']?.toString() ?? 'text',
      ),
      textContent: json['text_content']?.toString(),
      voiceUrl: json['voice_url']?.toString(),
      voiceDurationSeconds: (json['voice_duration_seconds'] as num?)?.toInt(),
      voiceTranscription: json['voice_transcription']?.toString(),
      imageUrl: json['image_url']?.toString(),
      priceOffer: (json['price_offer'] as num?)?.toDouble(),
      locationData: json['location_data'] as Map<String, dynamic>?,
      isRead: json['is_read'] as bool? ?? false,
      createdAt:
          DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),
    );
  }

  bool get isVoice => messageType == MessageType.voice;
  bool get isPriceOffer => messageType == MessageType.priceOffer;
  bool get isLocation => messageType == MessageType.location;
  bool get isImage => messageType == MessageType.image;

  String get voiceDurationLabel {
    if (voiceDurationSeconds == null) return '';
    final min = voiceDurationSeconds! ~/ 60;
    final sec = voiceDurationSeconds! % 60;
    return '$min:${sec.toString().padLeft(2, '0')}';
  }

  @override
  List<Object?> get props => [
    id,
    chatId,
    senderId,
    messageType,
    createdAt,
    isRead,
  ];
}

enum MessageType { text, voice, image, priceOffer, location, system }

extension MessageTypeExtension on MessageType {
  String get label {
    switch (this) {
      case MessageType.text:
        return 'text';
      case MessageType.voice:
        return 'voice';
      case MessageType.image:
        return 'image';
      case MessageType.priceOffer:
        return 'price_offer';
      case MessageType.location:
        return 'location';
      case MessageType.system:
        return 'system';
    }
  }

  static MessageType fromString(String value) {
    switch (value) {
      case 'text':
        return MessageType.text;
      case 'voice':
        return MessageType.voice;
      case 'image':
        return MessageType.image;
      case 'price_offer':
        return MessageType.priceOffer;
      case 'location':
        return MessageType.location;
      case 'system':
        return MessageType.system;
      default:
        return MessageType.text;
    }
  }
}
