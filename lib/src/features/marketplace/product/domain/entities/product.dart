import 'package:equatable/equatable.dart';

/// Core product entity — "Fastest local marketplace" ready
class Product extends Equatable {
  final String id;
  final String name;
  final String description;
  final double price;
  final String currency;
  final List<String> imageUrls;
  final String categoryId;
  final String categoryName;
  final String sellerId;
  final String sellerName;
  final int sellerTrustScore;
  final bool sellerIsVerified;
  final String sellerVerificationLevel;
  final bool sellerPremiumTrusted;
  final int stockQuantity;
  final bool isAvailable;
  final double? rating;
  final int? reviewCount;
  final String? location;
  final String? area;
  final String? countryCode;
  final double? latitude;
  final double? longitude;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? cachedAt;

  // --- Launch differentiators ---

  /// Urgent sale flag
  final bool isUrgent;
  final String?
  urgentReason; // need_money_today, moving_out, must_sell_this_week
  final DateTime? urgentExpiresAt;

  /// Real photo verification
  final bool isRealPhoto;
  final Map<String, dynamic>? photoMetadata;

  /// Availability filters
  final bool pickupAvailableToday;
  final bool sellerOnline;

  /// Safe meetup
  final List<Map<String, dynamic>> safeMeetupPoints;

  /// Delivery
  final bool deliveryAvailable;
  final String deliveryRiskLevel; // low, medium, high

  /// Area pricing
  final double? areaPriceAvg;
  final double? areaPriceLowest;
  final int areaSimilarCount;

  /// Engagement
  final int viewCount;
  final int shareCount;
  final List<String> voiceNoteUrls;

  /// Condition: 'New', 'Used - Like New', 'Used - Good', 'Used - Fair'
  final String condition;

  /// Moderation
  final String moderationStatus;
  final String? rejectionReason;

  /// Expiry
  final DateTime? expiresAt;
  final bool autoRenewed;

  // Sponsored ads
  final bool isSponsored;
  final DateTime? sponsoredUntil;
  final int sponsoredPriority;

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.currency,
    required this.imageUrls,
    required this.categoryId,
    required this.categoryName,
    required this.sellerId,
    required this.sellerName,
    this.sellerTrustScore = 50,
    this.sellerIsVerified = false,
    this.sellerVerificationLevel = 'none',
    this.sellerPremiumTrusted = false,
    this.stockQuantity = 1,
    this.isAvailable = true,
    this.rating,
    this.reviewCount,
    this.location,
    this.area,
    this.countryCode,
    this.latitude,
    this.longitude,
    required this.createdAt,
    required this.updatedAt,
    this.cachedAt,
    // New fields
    this.isUrgent = false,
    this.urgentReason,
    this.urgentExpiresAt,
    this.isRealPhoto = false,
    this.photoMetadata,
    this.pickupAvailableToday = false,
    this.sellerOnline = false,
    this.safeMeetupPoints = const [],
    this.deliveryAvailable = false,
    this.deliveryRiskLevel = 'low',
    this.areaPriceAvg,
    this.areaPriceLowest,
    this.areaSimilarCount = 0,
    this.viewCount = 0,
    this.shareCount = 0,
    this.voiceNoteUrls = const [],
    this.moderationStatus = 'pending',
    this.rejectionReason,
    this.condition = 'New',
    this.expiresAt,
    this.autoRenewed = false,
    this.isSponsored = false,
    this.sponsoredUntil,
    this.sponsoredPriority = 0,
  });

  // Computed
  bool get isLowestPriceInArea =>
      areaPriceLowest != null && price <= areaPriceLowest!;

  String get urgencyLabel {
    if (!isUrgent) return '';
    const labels = {
      'need_money_today': 'Need money today',
      'moving_out': 'Moving out',
      'must_sell_this_week': 'Must sell this week',
    };
    return labels[urgentReason] ?? 'Urgent';
  }

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  int get daysUntilExpiry =>
      expiresAt != null ? expiresAt!.difference(DateTime.now()).inDays : 7;

  String get riskEmoji {
    switch (deliveryRiskLevel) {
      case 'high':
        return '⚠️';
      case 'medium':
        return '🟡';
      case 'low':
        return '🟢';
      default:
        return '🟢';
    }
  }

  Product copyWith({
    String? id,
    String? name,
    String? description,
    double? price,
    String? currency,
    List<String>? imageUrls,
    String? categoryId,
    String? categoryName,
    String? sellerId,
    String? sellerName,
    int? sellerTrustScore,
    bool? sellerIsVerified,
    String? sellerVerificationLevel,
    bool? sellerPremiumTrusted,
    int? stockQuantity,
    bool? isAvailable,
    double? rating,
    int? reviewCount,
    String? location,
    String? area,
    String? countryCode,
    double? latitude,
    double? longitude,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? cachedAt,
    bool? isUrgent,
    String? urgentReason,
    DateTime? urgentExpiresAt,
    bool? isRealPhoto,
    Map<String, dynamic>? photoMetadata,
    bool? pickupAvailableToday,
    bool? sellerOnline,
    List<Map<String, dynamic>>? safeMeetupPoints,
    bool? deliveryAvailable,
    String? deliveryRiskLevel,
    double? areaPriceAvg,
    double? areaPriceLowest,
    int? areaSimilarCount,
    int? viewCount,
    int? shareCount,
    List<String>? voiceNoteUrls,
    String? moderationStatus,
    String? rejectionReason,
    String? condition,
    DateTime? expiresAt,
    bool? autoRenewed,
    bool? isSponsored,
    DateTime? sponsoredUntil,
    int? sponsoredPriority,
  }) {
    return Product(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      imageUrls: imageUrls ?? this.imageUrls,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      sellerId: sellerId ?? this.sellerId,
      sellerName: sellerName ?? this.sellerName,
      sellerTrustScore: sellerTrustScore ?? this.sellerTrustScore,
      sellerIsVerified: sellerIsVerified ?? this.sellerIsVerified,
      sellerVerificationLevel:
          sellerVerificationLevel ?? this.sellerVerificationLevel,
      sellerPremiumTrusted: sellerPremiumTrusted ?? this.sellerPremiumTrusted,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      isAvailable: isAvailable ?? this.isAvailable,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      location: location ?? this.location,
      area: area ?? this.area,
      countryCode: countryCode ?? this.countryCode,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      cachedAt: cachedAt ?? this.cachedAt,
      isUrgent: isUrgent ?? this.isUrgent,
      urgentReason: urgentReason ?? this.urgentReason,
      urgentExpiresAt: urgentExpiresAt ?? this.urgentExpiresAt,
      isRealPhoto: isRealPhoto ?? this.isRealPhoto,
      photoMetadata: photoMetadata ?? this.photoMetadata,
      pickupAvailableToday: pickupAvailableToday ?? this.pickupAvailableToday,
      sellerOnline: sellerOnline ?? this.sellerOnline,
      safeMeetupPoints: safeMeetupPoints ?? this.safeMeetupPoints,
      deliveryAvailable: deliveryAvailable ?? this.deliveryAvailable,
      deliveryRiskLevel: deliveryRiskLevel ?? this.deliveryRiskLevel,
      areaPriceAvg: areaPriceAvg ?? this.areaPriceAvg,
      areaPriceLowest: areaPriceLowest ?? this.areaPriceLowest,
      areaSimilarCount: areaSimilarCount ?? this.areaSimilarCount,
      viewCount: viewCount ?? this.viewCount,
      shareCount: shareCount ?? this.shareCount,
      voiceNoteUrls: voiceNoteUrls ?? this.voiceNoteUrls,
      moderationStatus: moderationStatus ?? this.moderationStatus,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      condition: condition ?? this.condition,
      expiresAt: expiresAt ?? this.expiresAt,
      autoRenewed: autoRenewed ?? this.autoRenewed,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    price,
    currency,
    sellerId,
    sellerTrustScore,
    sellerIsVerified,
    sellerVerificationLevel,
    sellerPremiumTrusted,
    categoryId,
    isAvailable,
    isUrgent,
    pickupAvailableToday,
    moderationStatus,
    viewCount,
    condition,
  ];
}

/// Product category entity
class ProductCategory extends Equatable {
  final String id;
  final String name;
  final String? iconUrl;
  final String? description;
  final int productCount;
  final int sortOrder;
  final String riskLevel;
  final String? riskRecommendation;

  const ProductCategory({
    required this.id,
    required this.name,
    this.iconUrl,
    this.description,
    this.productCount = 0,
    this.sortOrder = 0,
    this.riskLevel = 'low',
    this.riskRecommendation,
  });

  @override
  List<Object?> get props => [id, name, productCount];
}
