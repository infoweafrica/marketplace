/// Boost package types with pricing
enum BoostPackage {
  basic(
    label: 'Basic Boost',
    description: 'Slight ranking increase',
    durationHours: 24,
    amountMWK: 500,
  ),
  popular(
    label: 'Popular Boost',
    description: 'Appears near top',
    durationHours: 72,
    amountMWK: 1500,
  ),
  premium(
    label: 'Premium Spotlight',
    description: 'Homepage + category featured',
    durationHours: 168,
    amountMWK: 3500,
  ),
  mega(
    label: 'Mega Boost',
    description: 'Priority everywhere',
    durationHours: 336,
    amountMWK: 7000,
  );

  final String label;
  final String description;
  final int durationHours;
  final int amountMWK;

  const BoostPackage({
    required this.label,
    required this.description,
    required this.durationHours,
    required this.amountMWK,
  });

  String get displayAmount => 'MWK $amountMWK';
  String get displayDuration {
    if (durationHours < 24) return '${durationHours}h';
    final days = durationHours ~/ 24;
    return '$days day${days > 1 ? 's' : ''}';
  }
}

/// What type of content is being boosted
enum BoostTargetType {
  product,
  job,
  service,
  vehicle,
  event,
  post,
  music;

  String get displayName => switch (this) {
    BoostTargetType.product => 'Product',
    BoostTargetType.job => 'Job',
    BoostTargetType.service => 'Service',
    BoostTargetType.vehicle => 'Vehicle',
    BoostTargetType.event => 'Event',
    BoostTargetType.post => 'Post',
    BoostTargetType.music => 'Music',
  };
}

/// A boost record
class Boost {
  final String id;
  final String userId;
  final BoostTargetType targetType;
  final String targetId;
  final BoostPackage packageType;
  final double amount;
  final String currency;
  final String? transactionId;
  final String paymentStatus;
  final DateTime startAt;
  final DateTime endAt;
  final bool isActive;
  final int impressions;
  final int clicks;
  final int contacts;
  final int conversions;
  final String? locationTarget;
  final DateTime createdAt;
  final DateTime updatedAt;

  const Boost({
    required this.id,
    required this.userId,
    required this.targetType,
    required this.targetId,
    required this.packageType,
    required this.amount,
    this.currency = 'MWK',
    this.transactionId,
    this.paymentStatus = 'pending',
    required this.startAt,
    required this.endAt,
    this.isActive = false,
    this.impressions = 0,
    this.clicks = 0,
    this.contacts = 0,
    this.conversions = 0,
    this.locationTarget,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isExpired => DateTime.now().isAfter(endAt);
  bool get isCurrentlyActive => isActive && !isExpired;

  int get boostScore {
    return switch (packageType) {
      BoostPackage.basic => 10,
      BoostPackage.popular => 30,
      BoostPackage.premium => 60,
      BoostPackage.mega => 100,
    };
  }

  factory Boost.fromJson(Map<String, dynamic> json) {
    return Boost(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      targetType: BoostTargetType.values.firstWhere(
        (e) => e.name == json['target_type'],
        orElse: () => BoostTargetType.product,
      ),
      targetId: json['target_id'] as String,
      packageType: BoostPackage.values.firstWhere(
        (e) => e.name == json['package_type'],
        orElse: () => BoostPackage.basic,
      ),
      amount: (json['amount'] as num).toDouble(),
      currency: json['currency'] as String? ?? 'MWK',
      transactionId: json['transaction_id'] as String?,
      paymentStatus: json['payment_status'] as String? ?? 'pending',
      startAt: DateTime.parse(json['start_at'] as String),
      endAt: DateTime.parse(json['end_at'] as String),
      isActive: json['is_active'] as bool? ?? false,
      impressions: json['impressions'] as int? ?? 0,
      clicks: json['clicks'] as int? ?? 0,
      contacts: json['contacts'] as int? ?? 0,
      conversions: json['conversions'] as int? ?? 0,
      locationTarget: json['location_target'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'target_type': targetType.name,
    'target_id': targetId,
    'package_type': packageType.name,
    'amount': amount,
    'currency': currency,
    'transaction_id': transactionId,
    'payment_status': paymentStatus,
    'start_at': startAt.toIso8601String(),
    'end_at': endAt.toIso8601String(),
    'is_active': isActive,
    'impressions': impressions,
    'clicks': clicks,
    'contacts': contacts,
    'conversions': conversions,
    'location_target': locationTarget,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };
}
