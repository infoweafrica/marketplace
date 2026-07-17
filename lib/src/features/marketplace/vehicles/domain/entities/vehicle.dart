class Vehicle {
  final String id;
  final String sellerId;
  final String sellerName;
  final String sellerPhone;
  final String title;
  final String description;
  final String make;
  final String model;
  final int year;
  final int mileageKm;
  final String condition;
  final String transmission;
  final String fuelType;
  final String bodyType;
  final String color;
  final double price;
  final String currency;
  final bool isNegotiable;
  final String registrationNumber;
  final String vinNumber;
  final String ownershipType;
  final List<String> imageUrls;
  final bool isActive;
  final bool isSold;
  final String moderationStatus;
  final String? rejectionReason;
  final bool isFeatured;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const Vehicle({
    required this.id,
    this.sellerId = '',
    this.sellerName = '',
    this.sellerPhone = '',
    this.title = '',
    this.description = '',
    this.make = '',
    this.model = '',
    this.year = 0,
    this.mileageKm = 0,
    this.condition = 'used',
    this.transmission = '',
    this.fuelType = '',
    this.bodyType = '',
    this.color = '',
    this.price = 0,
    this.currency = 'MWK',
    this.isNegotiable = true,
    this.registrationNumber = '',
    this.vinNumber = '',
    this.ownershipType = '',
    this.imageUrls = const [],
    this.isActive = true,
    this.isSold = false,
    this.moderationStatus = 'pending',
    this.rejectionReason,
    this.isFeatured = false,
    required this.createdAt,
    this.expiresAt,
  });

  bool get isExpired => expiresAt != null && expiresAt!.isBefore(DateTime.now());
  bool get isRejected => moderationStatus == 'rejected';
  bool get isPending => moderationStatus == 'pending';

  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id']?.toString() ?? '',
      sellerId: json['seller_id']?.toString() ?? '',
      sellerName: json['seller_name']?.toString() ?? '',
      sellerPhone: json['seller_phone']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      make: json['make']?.toString() ?? '',
      model: json['model']?.toString() ?? '',
      year: (json['year'] as num?)?.toInt() ?? 0,
      mileageKm: (json['mileage_km'] as num?)?.toInt() ?? 0,
      condition: json['condition']?.toString() ?? 'used',
      transmission: json['transmission']?.toString() ?? '',
      fuelType: json['fuel_type']?.toString() ?? '',
      bodyType: json['body_type']?.toString() ?? '',
      color: json['color']?.toString() ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: json['currency']?.toString() ?? 'MWK',
      isNegotiable: json['is_negotiable'] as bool? ?? true,
      registrationNumber: json['registration_number']?.toString() ?? '',
      vinNumber: json['vin_number']?.toString() ?? '',
      ownershipType: json['ownership_type']?.toString() ?? '',
      imageUrls: (json['image_urls'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isActive: json['is_active'] as bool? ?? true,
      isSold: json['is_sold'] as bool? ?? false,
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

class VehicleInquiry {
  final String id;
  final String vehicleId;
  final String buyerId;
  final String buyerName;
  final String buyerPhone;
  final String message;
  final double? offerPrice;
  final bool isRead;
  final String status;
  final DateTime createdAt;

  const VehicleInquiry({
    required this.id,
    this.vehicleId = '',
    this.buyerId = '',
    this.buyerName = '',
    this.buyerPhone = '',
    this.message = '',
    this.offerPrice,
    this.isRead = false,
    this.status = 'pending',
    required this.createdAt,
  });

  factory VehicleInquiry.fromJson(Map<String, dynamic> json) {
    return VehicleInquiry(
      id: json['id']?.toString() ?? '',
      vehicleId: json['vehicle_id']?.toString() ?? '',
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
