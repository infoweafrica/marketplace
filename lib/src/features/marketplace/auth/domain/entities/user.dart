import 'package:equatable/equatable.dart';

enum UserRole {
  buyer,
  seller,
  admin,
  employer,
  // ignore: constant_identifier_names
  job_seeker,
  // ignore: constant_identifier_names
  service_provider,
  driver,
  creator,
  // ignore: constant_identifier_names
  property_agent,
  // ignore: constant_identifier_names
  vehicle_dealer;

  String get value => name;

  static UserRole fromString(String value) {
    return UserRole.values.firstWhere(
      (e) => e.name == value,
      orElse: () => UserRole.buyer,
    );
  }

  bool get canSell => this == seller || this == admin;
  bool get canBuy => this == buyer || this == admin;
  bool get isAdmin => this == admin;
}

class WeAfricaUser extends Equatable {
  final String uid;
  final String phoneNumber;
  final String? displayName;
  final String? photoUrl;
  final String? email;
  final UserRole role;
  final String countryCode;
  final String currencyCode;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final bool isVerified;
  final String? fcmToken;
  final int verificationLevel;
  final List<String> activeRoles;

  // Profile completion fields (mapped from Supabase public.users)
  final String? businessName;
  final String? businessAddress;
  final String? storeBannerUrl;
  final String? businessHours;
  final String? nationalIdUrl;
  final bool idVerified;
  final bool businessVerified;
  final bool premiumTrusted;
  final int totalListings;

  const WeAfricaUser({
    required this.uid,
    required this.phoneNumber,
    this.displayName,
    this.photoUrl,
    this.email,
    this.role = UserRole.buyer,
    this.countryCode = 'MW',
    this.currencyCode = 'MWK',
    required this.createdAt,
    this.lastLoginAt,
    this.isVerified = false,
    this.fcmToken,
    this.verificationLevel = 0,
    this.activeRoles = const ['buyer'],
    this.businessName,
    this.businessAddress,
    this.storeBannerUrl,
    this.businessHours,
    this.nationalIdUrl,
    this.idVerified = false,
    this.businessVerified = false,
    this.premiumTrusted = false,
    this.totalListings = 0,
  });

  WeAfricaUser copyWith({
    String? uid,
    String? phoneNumber,
    String? displayName,
    String? photoUrl,
    String? email,
    UserRole? role,
    String? countryCode,
    String? currencyCode,
    DateTime? createdAt,
    DateTime? lastLoginAt,
    bool? isVerified,
    String? fcmToken,
    int? verificationLevel,
    List<String>? activeRoles,
    String? businessName,
    String? businessAddress,
    String? storeBannerUrl,
    String? businessHours,
    String? nationalIdUrl,
    bool? idVerified,
    bool? businessVerified,
    bool? premiumTrusted,
    int? totalListings,
  }) {
    return WeAfricaUser(
      uid: uid ?? this.uid,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      email: email ?? this.email,
      role: role ?? this.role,
      countryCode: countryCode ?? this.countryCode,
      currencyCode: currencyCode ?? this.currencyCode,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      isVerified: isVerified ?? this.isVerified,
      fcmToken: fcmToken ?? this.fcmToken,
      verificationLevel: verificationLevel ?? this.verificationLevel,
      activeRoles: activeRoles ?? this.activeRoles,
      businessName: businessName ?? this.businessName,
      businessAddress: businessAddress ?? this.businessAddress,
      storeBannerUrl: storeBannerUrl ?? this.storeBannerUrl,
      businessHours: businessHours ?? this.businessHours,
      nationalIdUrl: nationalIdUrl ?? this.nationalIdUrl,
      idVerified: idVerified ?? this.idVerified,
      businessVerified: businessVerified ?? this.businessVerified,
      premiumTrusted: premiumTrusted ?? this.premiumTrusted,
      totalListings: totalListings ?? this.totalListings,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'phoneNumber': phoneNumber,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'email': email,
      'role': role.name,
      'countryCode': countryCode,
      'currencyCode': currencyCode,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'isVerified': isVerified,
      'fcmToken': fcmToken,
      'verificationLevel': verificationLevel,
      'activeRoles': activeRoles,
      'businessName': businessName,
      'businessAddress': businessAddress,
      'storeBannerUrl': storeBannerUrl,
      'businessHours': businessHours,
      'nationalIdUrl': nationalIdUrl,
      'idVerified': idVerified,
      'businessVerified': businessVerified,
      'premiumTrusted': premiumTrusted,
      'totalListings': totalListings,
    };
  }

  factory WeAfricaUser.fromJson(Map<String, dynamic> json) {
    return WeAfricaUser(
      uid: json['uid']?.toString() ?? json['id']?.toString() ?? '',
      phoneNumber: json['phoneNumber']?.toString() ?? json['phone_number']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? json['display_name']?.toString(),
      photoUrl: json['photoUrl']?.toString() ?? json['photo_url']?.toString(),
      email: json['email']?.toString(),
      role: UserRole.fromString(json['role'] as String? ?? 'buyer'),
      countryCode: json['countryCode'] as String? ?? 'KE',
      currencyCode: json['currencyCode'] as String? ?? 'MWK',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? json['created_at']?.toString() ?? '') ?? DateTime.now(),
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.tryParse(json['lastLoginAt']?.toString() ?? '') ?? DateTime.now()
          : null,
      isVerified: json['isVerified'] as bool? ?? false,
      fcmToken: json['fcmToken'] as String?,
      verificationLevel: (json['verificationLevel'] as num?)?.toInt() ?? 0,
      activeRoles:
          (json['activeRoles'] as List<dynamic>?)?.cast<String>() ?? ['buyer'],
      businessName: json['businessName'] as String? ?? json['business_name'] as String?,
      businessAddress: json['businessAddress'] as String? ?? json['business_address'] as String?,
      storeBannerUrl: json['storeBannerUrl'] as String? ?? json['store_banner_url'] as String?,
      businessHours: json['businessHours'] as String? ?? json['business_hours'] as String?,
      nationalIdUrl: json['nationalIdUrl'] as String? ?? json['national_id_url'] as String?,
      idVerified: json['idVerified'] as bool? ?? json['id_verified'] as bool? ?? false,
      businessVerified: json['businessVerified'] as bool? ?? json['business_verified'] as bool? ?? false,
      premiumTrusted: json['premiumTrusted'] as bool? ?? json['premium_trusted'] as bool? ?? false,
      totalListings: (json['totalListings'] as num?)?.toInt() ?? (json['total_listings'] as num?)?.toInt() ?? 0,
    );
  }

  @override
  List<Object?> get props => [
    uid,
    phoneNumber,
    displayName,
    role,
    countryCode,
    isVerified,
    verificationLevel,
    activeRoles,
    businessName,
    businessAddress,
    idVerified,
    businessVerified,
    premiumTrusted,
    totalListings,
  ];
}
