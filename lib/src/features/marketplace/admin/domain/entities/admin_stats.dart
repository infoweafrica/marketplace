class AdminStats {
  final int totalUsers;
  final int totalSellers;
  final int totalBuyers;
  final int totalProducts;
  final int activeProducts;
  final int totalOrders;
  final int pendingOrders;
  final int completedOrders;
  final double totalRevenue;
  final String revenueCurrency;
  final int pendingDisputes;
  final int resolvedDisputes;

  // New growth & ops fields
  final int suspendedUsers;
  final int pendingProducts;
  final int failedPayments;
  final double totalGmv;
  final int pendingModeration;
  final int activeDrivers;
  final int activeDeliveries;
  final int activePromotions;
  final int activeAds;
  final int activeSubscriptions;

  // ─── Seller-specific statistics ───────────────────────
  final int verifiedSellers;
  final int pendingVerification;
  final int suspendedSellers;
  final int businessSellers;
  final int individualSellers;
  final int activeSellers;
  final int newSellersThisMonth;
  final int topRevenueSellers;
  final int reportedSellers;

  const AdminStats({
    required this.totalUsers,
    required this.totalSellers,
    required this.totalBuyers,
    required this.totalProducts,
    required this.activeProducts,
    required this.totalOrders,
    required this.pendingOrders,
    required this.completedOrders,
    required this.totalRevenue,
    this.revenueCurrency = 'KES',
    this.pendingDisputes = 0,
    this.resolvedDisputes = 0,
    this.suspendedUsers = 0,
    this.pendingProducts = 0,
    this.failedPayments = 0,
    this.totalGmv = 0,
    this.pendingModeration = 0,
    this.activeDrivers = 0,
    this.activeDeliveries = 0,
    this.activePromotions = 0,
    this.activeAds = 0,
    this.activeSubscriptions = 0,
    this.verifiedSellers = 0,
    this.pendingVerification = 0,
    this.suspendedSellers = 0,
    this.businessSellers = 0,
    this.individualSellers = 0,
    this.activeSellers = 0,
    this.newSellersThisMonth = 0,
    this.topRevenueSellers = 0,
    this.reportedSellers = 0,
  });

  factory AdminStats.empty() => const AdminStats(
    totalUsers: 0,
    totalSellers: 0,
    totalBuyers: 0,
    totalProducts: 0,
    activeProducts: 0,
    totalOrders: 0,
    pendingOrders: 0,
    completedOrders: 0,
    totalRevenue: 0,
  );

  factory AdminStats.fromJson(Map<String, dynamic> json) {
    return AdminStats(
      totalUsers: (json['total_users'] as num?)?.toInt() ?? 0,
      totalSellers: (json['total_sellers'] as num?)?.toInt() ?? 0,
      totalBuyers: (json['total_buyers'] as num?)?.toInt() ?? 0,
      totalProducts: (json['total_products'] as num?)?.toInt() ?? 0,
      activeProducts: (json['active_products'] as num?)?.toInt() ?? 0,
      totalOrders: (json['total_orders'] as num?)?.toInt() ?? 0,
      pendingOrders: (json['pending_orders'] as num?)?.toInt() ?? 0,
      completedOrders: (json['completed_orders'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0,
      suspendedUsers: (json['suspended_users'] as num?)?.toInt() ?? 0,
      pendingProducts: (json['pending_products'] as num?)?.toInt() ?? 0,
      failedPayments: (json['failed_payments'] as num?)?.toInt() ?? 0,
      totalGmv: (json['total_gmv'] as num?)?.toDouble() ?? 0,
      pendingModeration: (json['pending_moderation'] as num?)?.toInt() ?? 0,
      activeDrivers: (json['active_drivers'] as num?)?.toInt() ?? 0,
      activeDeliveries: (json['active_deliveries'] as num?)?.toInt() ?? 0,
      activePromotions: (json['active_promotions'] as num?)?.toInt() ?? 0,
      activeAds: (json['active_ads'] as num?)?.toInt() ?? 0,
      activeSubscriptions: (json['active_subscriptions'] as num?)?.toInt() ?? 0,
      verifiedSellers: (json['verified_sellers'] as num?)?.toInt() ?? 0,
      pendingVerification: (json['pending_verification'] as num?)?.toInt() ?? 0,
      suspendedSellers: (json['suspended_sellers'] as num?)?.toInt() ?? 0,
      businessSellers: (json['business_sellers'] as num?)?.toInt() ?? 0,
      individualSellers: (json['individual_sellers'] as num?)?.toInt() ?? 0,
      activeSellers: (json['active_sellers'] as num?)?.toInt() ?? 0,
      newSellersThisMonth:
          (json['new_sellers_this_month'] as num?)?.toInt() ?? 0,
      topRevenueSellers: (json['top_revenue_sellers'] as num?)?.toInt() ?? 0,
      reportedSellers: (json['reported_sellers'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminUser {
  final String id;
  final String phoneNumber;
  final String? displayName;
  final String? email;
  final String role;
  final DateTime createdAt;
  final bool isVerified;

  // New seller verification fields
  final bool isVerifiedSeller;
  final String? verifiedBadge;
  final DateTime? verifiedAt;
  final String verificationLevel;
  final String kycStatus;
  final String? nationalIdUrl;
  final String? passportUrl;
  final String? drivingLicenceUrl;
  final String? businessCertificateUrl;
  final String? businessRegistrationUrl;
  final String? taxCertificateUrl;
  final String? proofOfAddressUrl;
  final String? selfieVerificationUrl;
  final String? businessName;
  final String? businessAddress;
  final String? district;
  final String? profilePhotoUrl;
  final String sellerType; // business, individual
  final bool suspended;
  final String? suspendedReason;
  final DateTime? suspendedAt;
  final int maxListings;
  final DateTime? lastActiveAt;
  final String subscriptionPlan; // basic, silver, gold, enterprise
  final DateTime? subscriptionStartDate;
  final DateTime? subscriptionEndDate;
  final bool subscriptionAutoRenew;
  final double walletBalance;
  final double totalRevenueGenerated;
  final double sponsoredRevenue;
  final double vatPaid;
  final double promotionSpending;
  final double subscriptionSpending;
  final double pendingPayments;
  final int productsCount;
  final int approvedProducts;
  final int pendingProducts;
  final int rejectedProducts;
  final int sponsoredProducts;
  final int featuredProducts;
  final int hiddenProducts;
  final int deletedProducts;
  final int totalViews;
  final int totalShares;
  final int totalFavorites;
  final int productsSold;
  final double conversionRate;
  final int scamReports;
  final int counterfeitReports;
  final int abuseReports;
  final int spamReports;
  final int fraudReports;

  const AdminUser({
    required this.id,
    required this.phoneNumber,
    this.displayName,
    this.email,
    required this.role,
    required this.createdAt,
    this.isVerified = true,
    this.isVerifiedSeller = false,
    this.verifiedBadge,
    this.verifiedAt,
    this.verificationLevel = 'none',
    this.kycStatus = 'unverified',
    this.nationalIdUrl,
    this.passportUrl,
    this.drivingLicenceUrl,
    this.businessCertificateUrl,
    this.businessRegistrationUrl,
    this.taxCertificateUrl,
    this.proofOfAddressUrl,
    this.selfieVerificationUrl,
    this.businessName,
    this.businessAddress,
    this.district,
    this.profilePhotoUrl,
    this.sellerType = 'individual',
    this.suspended = false,
    this.suspendedReason,
    this.suspendedAt,
    this.maxListings = 10,
    this.lastActiveAt,
    this.subscriptionPlan = 'basic',
    this.subscriptionStartDate,
    this.subscriptionEndDate,
    this.subscriptionAutoRenew = false,
    this.walletBalance = 0,
    this.totalRevenueGenerated = 0,
    this.sponsoredRevenue = 0,
    this.vatPaid = 0,
    this.promotionSpending = 0,
    this.subscriptionSpending = 0,
    this.pendingPayments = 0,
    this.productsCount = 0,
    this.approvedProducts = 0,
    this.pendingProducts = 0,
    this.rejectedProducts = 0,
    this.sponsoredProducts = 0,
    this.featuredProducts = 0,
    this.hiddenProducts = 0,
    this.deletedProducts = 0,
    this.totalViews = 0,
    this.totalShares = 0,
    this.totalFavorites = 0,
    this.productsSold = 0,
    this.conversionRate = 0,
    this.scamReports = 0,
    this.counterfeitReports = 0,
    this.abuseReports = 0,
    this.spamReports = 0,
    this.fraudReports = 0,
  });

  factory AdminUser.fromJson(Map<String, dynamic> json) {
    return AdminUser(
      id: json['id'] as String,
      phoneNumber: json['phone_number'] as String? ?? '',
      displayName: json['display_name'] as String?,
      email: json['email'] as String?,
      role: json['role'] as String? ?? 'buyer',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
      isVerified: json['is_verified'] as bool? ?? true,
      isVerifiedSeller: json['is_verified_seller'] as bool? ?? false,
      verifiedBadge: json['verified_badge'] as String?,
      verifiedAt: json['verified_at'] != null
          ? DateTime.parse(json['verified_at'] as String)
          : null,
      verificationLevel: json['verification_level'] as String? ?? 'none',
      kycStatus: json['kyc_status'] as String? ?? 'unverified',
      nationalIdUrl: json['national_id_url'] as String?,
      passportUrl: json['passport_url'] as String?,
      drivingLicenceUrl: json['driving_licence_url'] as String?,
      businessCertificateUrl: json['business_certificate_url'] as String?,
      businessRegistrationUrl: json['business_registration_url'] as String?,
      taxCertificateUrl: json['tax_certificate_url'] as String?,
      proofOfAddressUrl: json['proof_of_address_url'] as String?,
      selfieVerificationUrl: json['selfie_verification_url'] as String?,
      businessName: json['business_name'] as String?,
      businessAddress: json['business_address'] as String?,
      district: json['district'] as String?,
      profilePhotoUrl: json['profile_photo_url'] as String?,
      sellerType: json['seller_type'] as String? ?? 'individual',
      suspended: json['suspended'] as bool? ?? false,
      suspendedReason: json['suspended_reason'] as String?,
      suspendedAt: json['suspended_at'] != null
          ? DateTime.parse(json['suspended_at'] as String)
          : null,
      maxListings: (json['max_listings'] as num?)?.toInt() ?? 10,
      lastActiveAt: json['last_active_at'] != null
          ? DateTime.parse(json['last_active_at'] as String)
          : null,
      subscriptionPlan: json['subscription_plan'] as String? ?? 'basic',
      subscriptionStartDate: json['subscription_start_date'] != null
          ? DateTime.parse(json['subscription_start_date'] as String)
          : null,
      subscriptionEndDate: json['subscription_end_date'] != null
          ? DateTime.parse(json['subscription_end_date'] as String)
          : null,
      subscriptionAutoRenew:
          json['subscription_auto_renew'] as bool? ?? false,
      walletBalance: (json['wallet_balance'] as num?)?.toDouble() ?? 0,
      totalRevenueGenerated:
          (json['total_revenue_generated'] as num?)?.toDouble() ?? 0,
      sponsoredRevenue:
          (json['sponsored_revenue'] as num?)?.toDouble() ?? 0,
      vatPaid: (json['vat_paid'] as num?)?.toDouble() ?? 0,
      promotionSpending:
          (json['promotion_spending'] as num?)?.toDouble() ?? 0,
      subscriptionSpending:
          (json['subscription_spending'] as num?)?.toDouble() ?? 0,
      pendingPayments:
          (json['pending_payments'] as num?)?.toDouble() ?? 0,
      productsCount: (json['products_count'] as num?)?.toInt() ?? 0,
      approvedProducts: (json['approved_products'] as num?)?.toInt() ?? 0,
      pendingProducts:
          (json['pending_products_count'] as num?)?.toInt() ?? 0,
      rejectedProducts: (json['rejected_products'] as num?)?.toInt() ?? 0,
      sponsoredProducts: (json['sponsored_products'] as num?)?.toInt() ?? 0,
      featuredProducts: (json['featured_products'] as num?)?.toInt() ?? 0,
      hiddenProducts: (json['hidden_products'] as num?)?.toInt() ?? 0,
      deletedProducts: (json['deleted_products'] as num?)?.toInt() ?? 0,
      totalViews: (json['total_views'] as num?)?.toInt() ?? 0,
      totalShares: (json['total_shares'] as num?)?.toInt() ?? 0,
      totalFavorites: (json['total_favorites'] as num?)?.toInt() ?? 0,
      productsSold: (json['products_sold'] as num?)?.toInt() ?? 0,
      conversionRate:
          (json['conversion_rate'] as num?)?.toDouble() ?? 0,
      scamReports: (json['scam_reports'] as num?)?.toInt() ?? 0,
      counterfeitReports:
          (json['counterfeit_reports'] as num?)?.toInt() ?? 0,
      abuseReports: (json['abuse_reports'] as num?)?.toInt() ?? 0,
      spamReports: (json['spam_reports'] as num?)?.toInt() ?? 0,
      fraudReports: (json['fraud_reports'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminCountry {
  final String code;
  final String name;
  final String currencyCode;
  final String currencyName;
  final String phoneCode;
  final bool isActive;

  const AdminCountry({
    required this.code,
    required this.name,
    required this.currencyCode,
    this.currencyName = '',
    this.phoneCode = '+254',
    this.isActive = true,
  });

  factory AdminCountry.fromJson(Map<String, dynamic> json) {
    return AdminCountry(
      code: json['code'] as String,
      name: json['name'] as String? ?? '',
      currencyCode: json['currency_code'] as String? ?? 'KES',
      currencyName: json['currency_name'] as String? ?? '',
      phoneCode: json['phone_code'] as String? ?? '+254',
      isActive: json['is_active'] as bool? ?? true,
    );
  }
}

/// Seller audit log entry
class SellerAuditLog {
  final String id;
  final String adminId;
  final String adminName;
  final String action;
  final String? reason;
  final String? entityId;
  final DateTime createdAt;

  const SellerAuditLog({
    required this.id,
    required this.adminId,
    required this.adminName,
    required this.action,
    this.reason,
    this.entityId,
    required this.createdAt,
  });

  factory SellerAuditLog.fromJson(Map<String, dynamic> json) {
    return SellerAuditLog(
      id: json['id'] as String,
      adminId: json['admin_id'] as String? ?? '',
      adminName: json['admin_name'] as String? ?? 'System',
      action: json['action'] as String? ?? '',
      reason: json['reason'] as String?,
      entityId: json['entity_id'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }
}