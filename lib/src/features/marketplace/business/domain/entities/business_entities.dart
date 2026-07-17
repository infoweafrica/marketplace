class Review {
  final String id;
  final String reviewerUserId;
  final String reviewedUserId;
  final String orderId;
  final int rating;
  final String comment;
  final DateTime? createdAt;
  // Denormalized, joined in by the repository — not a database column.
  final String reviewerName;
  final String? reviewerPhotoUrl;

  const Review({
    required this.id,
    required this.reviewerUserId,
    required this.reviewedUserId,
    required this.orderId,
    required this.rating,
    this.comment = '',
    this.createdAt,
    this.reviewerName = '',
    this.reviewerPhotoUrl,
  });

  factory Review.fromJson(Map<String, dynamic> json) {
    return Review(
      id: json['id'] as String? ?? '',
      reviewerUserId: json['reviewer_user_id'] as String? ?? '',
      reviewedUserId: json['reviewed_user_id'] as String? ?? '',
      orderId: json['order_id'] as String? ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      comment: json['comment'] as String? ?? '',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'] as String) : null,
      reviewerName: json['reviewer_name'] as String? ?? 'WeAfrica User',
      reviewerPhotoUrl: json['reviewer_photo_url'] as String?,
    );
  }
}

/// Public business/seller profile — reads straight off the users table's
/// business_* columns, which existed before but were never populated or
/// shown anywhere in the app.
class BusinessProfile {
  final String userId;
  final String businessName;
  final String description;
  final String? category;
  final String address;
  final String hours;
  final String? phoneNumber;
  final String? whatsapp;
  final String? website;
  final String? bannerUrl;
  final List<String> photos;
  final double? latitude;
  final double? longitude;
  final bool isVerified;
  final bool businessVerified;
  final bool isBusiness;

  const BusinessProfile({
    required this.userId,
    this.businessName = '',
    this.description = '',
    this.category,
    this.address = '',
    this.hours = '',
    this.phoneNumber,
    this.whatsapp,
    this.website,
    this.bannerUrl,
    this.photos = const [],
    this.latitude,
    this.longitude,
    this.isVerified = false,
    this.businessVerified = false,
    this.isBusiness = false,
  });

  factory BusinessProfile.fromJson(Map<String, dynamic> json) {
    return BusinessProfile(
      userId: json['id'] as String? ?? '',
      businessName: json['business_name'] as String? ?? json['display_name'] as String? ?? '',
      description: json['business_description'] as String? ?? '',
      category: json['business_category'] as String?,
      address: json['business_address'] as String? ?? '',
      hours: json['business_hours'] as String? ?? '',
      phoneNumber: json['phone_number'] as String?,
      whatsapp: json['business_whatsapp'] as String?,
      website: json['business_website'] as String?,
      bannerUrl: json['store_banner_url'] as String?,
      photos: (json['business_photos'] as List?)?.cast<String>() ?? const [],
      latitude: (json['business_latitude'] as num?)?.toDouble(),
      longitude: (json['business_longitude'] as num?)?.toDouble(),
      isVerified: json['is_verified'] as bool? ?? false,
      businessVerified: json['business_verified'] as bool? ?? false,
      isBusiness: json['is_business'] as bool? ?? false,
    );
  }
}
