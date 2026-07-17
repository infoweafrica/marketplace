import 'package:flutter_riverpod/flutter_riverpod.dart';

/// WhatsApp share card data
class WhatsAppShareCard {
  final String productId;
  final String productName;
  final String price;
  final String location;
  final String? imageUrl;
  final String sellerName;
  final int trustScore;
  final bool isUrgent;
  final String? urgentReason;
  final String productLink;
  final String watermark;

  const WhatsAppShareCard({
    required this.productId,
    required this.productName,
    required this.price,
    required this.location,
    this.imageUrl,
    required this.sellerName,
    required this.trustScore,
    this.isUrgent = false,
    this.urgentReason,
    required this.productLink,
    this.watermark = 'WeAfrica',
  });

  /// Caption text with a share-tracking ref appended to the link, so a
  /// later visit to that link can be attributed back to this specific share.
  String captionWithRef(String? shareEventId) {
    final link = shareEventId == null ? productLink : '$productLink?ref=$shareEventId';
    final buffer = StringBuffer();
    buffer.writeln('📱 $productName');
    buffer.writeln('💰 $price');
    if (isUrgent) {
      const labels = {
        'need_money_today': '⚡ Need money today',
        'moving_out': '⚡ Moving out',
        'must_sell_this_week': '⚡ Must sell this week',
      };
      buffer.writeln(labels[urgentReason] ?? '⚡ Urgent');
    }
    buffer.writeln('⭐ Trust Score $trustScore/100');
    buffer.writeln('📍 $location');
    buffer.writeln();
    buffer.writeln('View on $watermark:');
    buffer.writeln(link);
    return buffer.toString();
  }

  /// Preview-only caption (no ref yet — that's generated per-share-action).
  String get caption => captionWithRef(null);

  String linkWithRef(String? shareEventId) =>
      shareEventId == null ? productLink : '$productLink?ref=$shareEventId';
}

class WhatsAppBoostNotifier extends StateNotifier<void> {
  WhatsAppBoostNotifier() : super(null);

  /// Build a share card for a product
  WhatsAppShareCard buildShareCard({
    required String productId,
    required String productName,
    required double price,
    required String currency,
    required String location,
    String? imageUrl,
    required String sellerName,
    required int trustScore,
    bool isUrgent = false,
    String? urgentReason,
  }) {
    final link = 'https://market.weafrica.net/product/$productId';

    return WhatsAppShareCard(
      productId: productId,
      productName: productName,
      price: '$currency ${price.toStringAsFixed(0)}',
      location: location,
      imageUrl: imageUrl,
      sellerName: sellerName,
      trustScore: trustScore,
      isUrgent: isUrgent,
      urgentReason: urgentReason,
      productLink: link,
      watermark: 'WeAfrica',
    );
  }
}

final whatsappBoostProvider =
    StateNotifierProvider<WhatsAppBoostNotifier, void>(
      (ref) => WhatsAppBoostNotifier(),
    );
