class Property {
  final String id;
  final String agentId;
  final String agentName;
  final String agentPhone;
  final String title;
  final String description;
  final String propertyType;
  final String listingType;
  final double price;
  final String currency;
  final bool isNegotiable;
  final int? bedrooms;
  final int? bathrooms;
  final double? sizeSqm;
  final bool furnished;
  final List<String> amenities;
  final List<String> imageUrls;
  final String location;
  final String area;
  final String countryCode;
  final bool isActive;
  final bool isSoldOrRented;
  final String moderationStatus;
  final String? rejectionReason;
  final bool isFeatured;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const Property({
    required this.id,
    this.agentId = '',
    this.agentName = '',
    this.agentPhone = '',
    this.title = '',
    this.description = '',
    this.propertyType = 'house',
    this.listingType = 'sale',
    this.price = 0,
    this.currency = 'MWK',
    this.isNegotiable = true,
    this.bedrooms,
    this.bathrooms,
    this.sizeSqm,
    this.furnished = false,
    this.amenities = const [],
    this.imageUrls = const [],
    this.location = '',
    this.area = '',
    this.countryCode = 'MW',
    this.isActive = true,
    this.isSoldOrRented = false,
    this.moderationStatus = 'pending',
    this.rejectionReason,
    this.isFeatured = false,
    required this.createdAt,
    this.expiresAt,
  });

  bool get isExpired => expiresAt != null && expiresAt!.isBefore(DateTime.now());
  bool get isRejected => moderationStatus == 'rejected';
  bool get isPending => moderationStatus == 'pending';
  bool get isForRent => listingType == 'rent';

  factory Property.fromJson(Map<String, dynamic> json) {
    return Property(
      id: json['id']?.toString() ?? '',
      agentId: json['agent_id']?.toString() ?? '',
      agentName: json['agent_name']?.toString() ?? '',
      agentPhone: json['agent_phone']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      propertyType: json['property_type']?.toString() ?? 'house',
      listingType: json['listing_type']?.toString() ?? 'sale',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: json['currency']?.toString() ?? 'MWK',
      isNegotiable: json['is_negotiable'] as bool? ?? true,
      bedrooms: (json['bedrooms'] as num?)?.toInt(),
      bathrooms: (json['bathrooms'] as num?)?.toInt(),
      sizeSqm: (json['size_sqm'] as num?)?.toDouble(),
      furnished: json['furnished'] as bool? ?? false,
      amenities: (json['amenities'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      imageUrls: (json['image_urls'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      location: json['location']?.toString() ?? '',
      area: json['area']?.toString() ?? '',
      countryCode: json['country_code']?.toString() ?? 'MW',
      isActive: json['is_active'] as bool? ?? true,
      isSoldOrRented: json['is_sold_or_rented'] as bool? ?? false,
      moderationStatus: json['moderation_status']?.toString() ?? 'pending',
      rejectionReason: json['rejection_reason']?.toString(),
      isFeatured: json['is_featured'] as bool? ?? false,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      expiresAt: json['expires_at'] != null
          ? DateTime.tryParse(json['expires_at'].toString())
          : null,
    );
  }
}

class PropertyInquiry {
  final String id;
  final String propertyId;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;
  final String message;
  final double? offerPrice;
  final bool isRead;
  final String status;
  final DateTime createdAt;

  const PropertyInquiry({
    required this.id,
    this.propertyId = '',
    this.buyerId = '',
    this.buyerName = '',
    this.buyerPhone = '',
    this.message = '',
    this.offerPrice,
    this.isRead = false,
    this.status = 'pending',
    required this.createdAt,
  });

  factory PropertyInquiry.fromJson(Map<String, dynamic> json) {
    return PropertyInquiry(
      id: json['id']?.toString() ?? '',
      propertyId: json['property_id']?.toString() ?? '',
      buyerId: json['buyer_id']?.toString() ?? '',
      buyerName: json['buyer_name']?.toString() ?? '',
      buyerPhone: json['buyer_phone']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      offerPrice: (json['offer_price'] as num?)?.toDouble(),
      isRead: json['is_read'] as bool? ?? false,
      status: json['status']?.toString() ?? 'pending',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
