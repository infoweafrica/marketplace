class VehicleTypes {
  static const List<MapEntry<String, String>> all = [
    MapEntry('bicycle', 'Bicycle'),
    MapEntry('motorcycle', 'Motorcycle'),
    MapEntry('car', 'Car'),
    MapEntry('van', 'Van'),
    MapEntry('truck', 'Truck'),
    MapEntry('walking', 'On Foot'),
  ];

  static String labelFor(String slug) =>
      all.firstWhere((e) => e.key == slug, orElse: () => MapEntry(slug, slug)).value;
}

class DriverProfile {
  final String id;
  final String userId;
  final String name;
  final String phoneNumber;
  final String? email;
  final String vehicleType;
  final String vehiclePlate;
  final String licenseNumber;
  final bool isActive;
  final bool isOnline;
  final double rating;
  final int totalDeliveries;

  const DriverProfile({
    required this.id,
    required this.userId,
    this.name = '',
    this.phoneNumber = '',
    this.email,
    this.vehicleType = 'motorcycle',
    this.vehiclePlate = '',
    this.licenseNumber = '',
    this.isActive = false,
    this.isOnline = false,
    this.rating = 5.0,
    this.totalDeliveries = 0,
  });

  factory DriverProfile.fromJson(Map<String, dynamic> json) => DriverProfile(
        id: json['id']?.toString() ?? '',
        userId: json['user_id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        phoneNumber: json['phone_number']?.toString() ?? '',
        email: json['email']?.toString(),
        vehicleType: json['vehicle_type']?.toString() ?? 'motorcycle',
        vehiclePlate: json['vehicle_plate']?.toString() ?? '',
        licenseNumber: json['license_number']?.toString() ?? '',
        isActive: json['is_active'] == true,
        isOnline: json['is_online'] == true,
        rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
        totalDeliveries: (json['total_deliveries'] as num?)?.toInt() ?? 0,
      );
}

class Delivery {
  final String id;
  final String orderId;
  final String? driverId;
  final String pickupAddress;
  final String deliveryAddress;
  final String status; // pending, accepted, picking_up, in_transit, delivered, cancelled, failed
  final double deliveryFee;
  final String currency;
  final String driverNotes;
  final DateTime? createdAt;
  final DateTime? deliveredAt;

  const Delivery({
    required this.id,
    required this.orderId,
    this.driverId,
    this.pickupAddress = '',
    this.deliveryAddress = '',
    this.status = 'pending',
    this.deliveryFee = 0,
    this.currency = 'MWK',
    this.driverNotes = '',
    this.createdAt,
    this.deliveredAt,
  });

  factory Delivery.fromJson(Map<String, dynamic> json) => Delivery(
        id: json['id']?.toString() ?? '',
        orderId: json['order_id']?.toString() ?? '',
        driverId: json['driver_id']?.toString(),
        pickupAddress: json['pickup_address']?.toString() ?? '',
        deliveryAddress: json['delivery_address']?.toString() ?? '',
        status: json['status']?.toString() ?? 'pending',
        deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ?? 0,
        currency: json['currency']?.toString() ?? 'MWK',
        driverNotes: json['driver_notes']?.toString() ?? '',
        createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
        deliveredAt: json['delivered_at'] != null ? DateTime.tryParse(json['delivered_at'].toString()) : null,
      );
}
