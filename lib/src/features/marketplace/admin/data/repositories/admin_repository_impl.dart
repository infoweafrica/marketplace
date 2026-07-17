import 'dart:convert';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/admin_stats.dart';
import '../../domain/repositories/admin_repository.dart';

class AdminRepositoryImpl implements AdminRepository {
  final SupabaseDatabaseDataSource _supabase;

  AdminRepositoryImpl(this._supabase);

  static const _users = 'users';
  static const _products = 'products';
  static const _orders = 'orders';
  static const _payments = 'payments';
  static const _disputes = 'disputes';
  static const _ads = 'advertisements';
  static const _promos = 'product_promotions';
  static const _countries = 'countries';
  static const _analytics = 'analytics_events';
  static const _modqueue = 'moderation_queue';
  static const _drivers = 'drivers';
  static const _deliveries = 'deliveries';
  static const _subPlans = 'subscription_plans';
  static const _subscriptions = 'subscriptions';
  static const _notifications = 'notifications';
  static const _coupons = 'coupons';
  static const _couponReds = 'coupon_redemptions';
  static const _revenue = 'platform_revenue';
  static const _payouts = 'seller_payouts';
  static const _withdrawals = 'withdrawals';
  static const _commissions = 'commissions';
  static const _paysec = 'payment_security';
  static const _payaudit = 'payment_audit_log';
  static const _vehicles = 'vehicles';
  static const _vehicleInsp = 'vehicle_inspections';
  static const _vehicleInq = 'vehicle_inquiries';
  static const _properties = 'properties';
  static const _propertyInq = 'property_inquiries';
  static const _jobs = 'job_posts';
  static const _jobApps = 'job_applications';
  static const _seekers = 'job_seekers';
  static const _employers = 'employers';
  static const _idv = 'identity_verifications';
  static const _fraud = 'fraud_reports';
  static const _wallets = 'seller_wallets';

  @override
  Future<AdminStats> getDashboardStats() async {
    try {
      final r = await Future.wait([
        _supabase.count(_users, filters: {'role': 'neq.admin'}),
        _supabase.count(_users, filters: {'role': 'eq.seller'}),
        _supabase.count(_users, filters: {'role': 'eq.buyer'}),
        _supabase.count(_products),
        _supabase.count(_products, filters: {'is_available': 'eq.true'}),
        _supabase.count(_orders),
        _supabase.count(_orders, filters: {'status': 'eq.pending'}),
        _supabase.count(_orders, filters: {'status': 'eq.delivered'}),
        _supabase.count(
          _products,
          filters: {'moderation_status': 'eq.pending'},
        ),
        _supabase.count(_orders, filters: {'payment_status': 'eq.failed'}),
        _supabase.count(_modqueue, filters: {'status': 'eq.pending'}),
        _supabase.count(_drivers, filters: {'is_active': 'eq.true'}),
        _supabase.count(
          _deliveries,
          filters: {'status': 'in.(pending,in_transit)'},
        ),
        _supabase.count(_promos, filters: {'status': 'eq.active'}),
        _supabase.count(_ads, filters: {'status': 'eq.active'}),
        _supabase.count(_subscriptions, filters: {'status': 'eq.active'}),
      ]);
      return AdminStats(
        totalUsers: r[0],
        totalSellers: r[1],
        totalBuyers: r[2],
        totalProducts: r[3],
        activeProducts: r[4],
        totalOrders: r[5],
        pendingOrders: r[6],
        completedOrders: r[7],
        totalRevenue: 0,
        pendingProducts: r[8],
        failedPayments: r[9],
        pendingModeration: r[10],
        activeDrivers: r[11],
        activeDeliveries: r[12],
        activePromotions: r[13],
        activeAds: r[14],
        activeSubscriptions: r[15],
      );
    } catch (_) {
      return AdminStats.empty();
    }
  }

  @override
  Future<List<AdminUser>> getUsers({
    String? role,
    int page = 1,
    int limit = 50,
  }) async {
    final rows = await _supabase.fetch(
      _users,
      filters: role != null ? {'role': 'eq.$role'} : null,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
    return rows.map((r) => AdminUser.fromJson(r)).toList();
  }

  @override
  Future<void> updateUserRole(String userId, String role) async {
    await _supabase.update(_users, userId, {'role': role});
  }

  @override
  Future<List<AdminUser>> getSellers() async {
    final rows = await _supabase.fetch(
      _users,
      filters: {'role': 'eq.seller'},
      orderBy: 'created_at.desc',
    );
    return rows.map((r) => AdminUser.fromJson(r)).toList();
  }

  @override
  Future<void> verifySeller(String sellerId) async {
    await _supabase.update(_users, sellerId, {'is_verified': true});
  }

  @override
  Future<void> approveSeller(String sellerId) async {
    await _supabase.update(_users, sellerId, {
      'role': 'seller',
      'is_verified': true,
    });
  }

  @override
  Future<void> rejectSeller(String sellerId) async {
    await _supabase.update(_users, sellerId, {
      'role': 'buyer',
      'is_verified': false,
    });
  }

  @override
  Future<void> suspendUser(String userId, String reason) async {
    await _supabase.update(_users, userId, {
      'suspended': true,
      'suspended_reason': reason,
      'suspended_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> unsuspendUser(String userId) async {
    await _supabase.update(_users, userId, {
      'suspended': false,
      'suspended_reason': null,
      'suspended_at': null,
    });
  }

  @override
  Future<void> setUserMaxListings(String userId, int max) async {
    await _supabase.update(_users, userId, {'max_listings': max});
  }

  @override
  Future<List<Map<String, dynamic>>> getProducts({
    int page = 1,
    int limit = 50,
    String? status,
  }) async {
    final filters = <String, String>{};
    if (status == 'active') {
      filters['is_available'] = 'eq.true';
    } else if (status == 'inactive')
      filters['is_available'] = 'eq.false';
    else if (status == 'pending')
      filters['moderation_status'] = 'eq.pending';
    return _supabase.fetch(
      _products,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
  }

  @override
  Future<void> approveProduct(String productId) async {
    final row = await _supabase.update(_products, productId, {
      'is_available': true,
      'moderation_status': 'approved',
    });
    final sellerId = row['seller_id']?.toString();
    if (sellerId != null && sellerId.isNotEmpty) {
      await sendAdminNotification(
        userId: sellerId,
        title: 'Product Approved',
        body: 'Your product "${row['name'] ?? 'listing'}" has been approved and is now live.',
        type: 'success',
        category: 'product',
        actionId: productId,
        actionType: 'product',
      );
    }
  }

  @override
  Future<void> rejectProduct(String productId, String reason) async {
    final row = await _supabase.update(_products, productId, {
      'is_available': false,
      'moderation_status': 'rejected',
      'rejection_reason': reason,
    });
    final sellerId = row['seller_id']?.toString();
    if (sellerId != null && sellerId.isNotEmpty) {
      await sendAdminNotification(
        userId: sellerId,
        title: 'Product Rejected',
        body: 'Your product "${row['name'] ?? 'listing'}" was rejected. Reason: $reason',
        type: 'warning',
        category: 'product',
      );
    }
  }

  @override
  Future<List<Map<String, dynamic>>> getOrders({
    int page = 1,
    int limit = 50,
    String? status,
  }) async {
    return _supabase.fetch(
      _orders,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
  }

  @override
  Future<void> resolveDispute(String orderId, String resolution) async {
    await _supabase.update(_orders, orderId, {
      'status': resolution,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getPayments({
    int page = 1,
    int limit = 50,
  }) async {
    return _supabase.fetch(
      _payments,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getDisputes({String? status}) async {
    return _supabase.fetch(
      _disputes,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<int> getTotalUsers() async => _supabase.count(_users);
  @override
  Future<int> getTotalProducts() async => _supabase.count(_products);
  @override
  Future<int> getTotalOrders() async => _supabase.count(_orders);

  // Ads
  @override
  Future<List<Map<String, dynamic>>> getAdvertisements({
    String? status,
    String? countryCode,
  }) async {
    final filters = <String, String>{};
    if (status != null) filters['status'] = 'eq.$status';
    if (countryCode != null) filters['country_code'] = 'eq.$countryCode';
    return _supabase.fetch(
      _ads,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<void> createAdvertisement(Map<String, dynamic> data) async {
    await _supabase.insert(_ads, data);
  }

  @override
  Future<void> approveAd(String adId) async {
    await _supabase.update(_ads, adId, {'status': 'active'});
  }

  @override
  Future<void> rejectAd(String adId) async {
    await _supabase.update(_ads, adId, {'status': 'rejected'});
  }

  @override
  Future<void> pauseAd(String adId) async {
    await _supabase.update(_ads, adId, {'status': 'paused'});
  }

  @override
  Future<void> resumeAd(String adId) async {
    await _supabase.update(_ads, adId, {'status': 'active'});
  }

  // Promotions
  @override
  Future<List<Map<String, dynamic>>> getPromotions({String? status}) async {
    return _supabase.fetch(
      _promos,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<void> createPromotion(Map<String, dynamic> data) async {
    await _supabase.insert(_promos, data);
  }

  @override
  Future<void> cancelPromotion(String promoId) async {
    await _supabase.update(_promos, promoId, {'status': 'cancelled'});
  }

  // Countries
  @override
  Future<List<AdminCountry>> getCountries() async {
    final rows = await _supabase.fetch(_countries, orderBy: 'name.asc');
    return rows.map((r) => AdminCountry.fromJson(r)).toList();
  }

  // Analytics
  @override
  Future<List<Map<String, dynamic>>> getAnalytics({
    String? countryCode,
    int days = 7,
  }) async {
    return _supabase.fetch(
      _analytics,
      filters: countryCode != null ? {'country_code': 'eq.$countryCode'} : null,
      orderBy: 'created_at.desc',
      limit: 1000,
    );
  }

  // Moderation
  @override
  Future<List<Map<String, dynamic>>> getModerationQueue({
    String? status,
  }) async {
    return _supabase.fetch(
      _modqueue,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<void> approveModeration(String id, String moderatorNotes) async {
    await _supabase.update(_modqueue, id, {
      'status': 'approved',
      'moderator_notes': moderatorNotes,
      'resolved_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> rejectModeration(String id, String moderatorNotes) async {
    await _supabase.update(_modqueue, id, {
      'status': 'rejected',
      'moderator_notes': moderatorNotes,
      'resolved_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> shadowbanItem(
    String targetType,
    String targetId,
    String reason,
  ) async {
    await _supabase.update(_modqueue, targetId, {
      'status': 'shadowbanned',
      'moderator_notes': reason,
      'resolved_at': DateTime.now().toIso8601String(),
    });
  }

  // Drivers
  @override
  Future<List<Map<String, dynamic>>> getDrivers({String? status}) async {
    final filters = <String, String>{};
    if (status == 'active') {
      filters['is_active'] = 'eq.true';
    } else if (status == 'inactive')
      filters['is_active'] = 'eq.false';
    return _supabase.fetch(
      _drivers,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getDeliveries({String? status}) async {
    return _supabase.fetch(
      _deliveries,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<void> activateDriver(String driverId) async {
    await _supabase.update(_drivers, driverId, {'is_active': true});
  }

  @override
  Future<void> deactivateDriver(String driverId) async {
    await _supabase.update(_drivers, driverId, {
      'is_active': false,
      'is_online': false,
    });
  }

  // Subscriptions
  @override
  Future<List<Map<String, dynamic>>> getSubscriptionPlans() async {
    return _supabase.fetch(_subPlans, orderBy: 'sort_order.asc');
  }

  @override
  Future<List<Map<String, dynamic>>> getSubscriptions({String? status}) async {
    return _supabase.fetch(
      _subscriptions,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<void> createSubscription(Map<String, dynamic> data) async {
    await _supabase.insert(_subscriptions, data);
  }

  @override
  Future<void> updateSubscriptionPlan(
    String subId,
    String planId,
    String planName,
  ) async {
    await _supabase.update(_subscriptions, subId, {
      'plan_id': planId,
      'plan_name': planName,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> renewSubscription(String subId, String newExpiresAt) async {
    await _supabase.update(_subscriptions, subId, {
      'expires_at': newExpiresAt,
      'status': 'active',
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> cancelSubscription(String subId) async {
    await _supabase.update(_subscriptions, subId, {'status': 'cancelled'});
  }

  // Notifications
  @override
  Future<void> sendAdminNotification({
    String? userId,
    required String title,
    required String body,
    String type = 'info',
    String category = 'general',
    String? actionId,
    String? actionType,
  }) async {
    await _supabase.insert(_notifications, {
      'user_id': userId,
      'title': title,
      'body': body,
      'type': type,
      'category': category,
      'action_id': actionId,
      'action_type': actionType,
      'read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  // Coupons
  @override
  Future<List<Map<String, dynamic>>> getCoupons({bool? isActive}) async {
    return _supabase.fetch(
      _coupons,
      filters: isActive != null ? {'is_active': 'eq.$isActive'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getCouponRedemptions({
    String? couponId,
  }) async {
    return _supabase.fetch(
      _couponReds,
      filters: couponId != null ? {'coupon_id': 'eq.$couponId'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<void> createCoupon(Map<String, dynamic> data) async {
    await _supabase.insert(_coupons, data);
  }

  @override
  Future<void> toggleCoupon(String couponId, bool active) async {
    await _supabase.update(_coupons, couponId, {'is_active': active});
  }

  // Revenue
  @override
  Future<List<Map<String, dynamic>>> getPlatformRevenue({String? type}) async {
    return _supabase.fetch(
      _revenue,
      filters: type != null ? {'revenue_type': 'eq.$type'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getSellerPayouts({String? status}) async {
    return _supabase.fetch(
      _payouts,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getWithdrawals({String? status}) async {
    return _supabase.fetch(
      _withdrawals,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getCommissions() async {
    return _supabase.fetch(_commissions, orderBy: 'country_code.asc');
  }

  @override
  Future<void> processPayout(String payoutId) async {
    await _supabase.update(_payouts, payoutId, {
      'status': 'completed',
      'processed_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> approveWithdrawal(String withdrawalId) async {
    await _supabase.update(_withdrawals, withdrawalId, {
      'status': 'completed',
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> rejectWithdrawal(String withdrawalId, String notes) async {
    await _supabase.update(_withdrawals, withdrawalId, {
      'status': 'rejected',
      'notes': notes,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<Map<String, dynamic>> getPaymentOverview({String? countryCode}) async {
    final rows = await _supabase.fetch(
      '_rpc/get_payment_overview',
      filters: countryCode != null ? {'p_country_code': countryCode} : null,
    );
    if (rows.isNotEmpty) return rows.first;
    return {
      'total_revenue': 0,
      'pending_payments': 0,
      'failed_payments': 0,
      'today_sales': 0,
      'commission_earned': 0,
      'payouts_pending': 0,
    };
  }

  // Payment Security
  @override
  Future<List<Map<String, dynamic>>> getPaymentSecurity({
    String? severity,
    String? status,
  }) async {
    final filters = <String, String>{};
    if (severity != null) filters['severity'] = 'eq.$severity';
    if (status != null) filters['status'] = 'eq.$status';
    return _supabase.fetch(
      _paysec,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<void> resolveSecurityAlert(
    String id,
    String status,
    String notes,
  ) async {
    await _supabase.update(_paysec, id, {
      'status': status,
      'notes': notes,
      'resolved_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getPaymentAuditLog({
    String? action,
  }) async {
    return _supabase.fetch(
      _payaudit,
      filters: action != null ? {'action': 'eq.$action'} : null,
      orderBy: 'created_at.desc',
    );
  }

  // Payments (transactions)
  @override
  Future<void> verifyPayment(String paymentId) async {
    await _supabase.update(_payments, paymentId, {
      'status': 'completed',
      'verified_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> markPaymentFailed(String paymentId, String reason) async {
    await _supabase.update(_payments, paymentId, {
      'status': 'failed',
      'raw_response': jsonEncode({'reason': reason}),
    });
  }

  @override
  Future<void> refundPayment(String paymentId, String reason) async {
    await _supabase.update(_payments, paymentId, {
      'status': 'refunded',
      'raw_response': jsonEncode({
        'refund_reason': reason,
        'refunded_at': DateTime.now().toIso8601String(),
      }),
    });
  }

  // Vehicles
  @override
  Future<List<Map<String, dynamic>>> getVehicles({
    String? status,
    int page = 1,
    int limit = 50,
  }) async {
    final filters = <String, String>{};
    if (status == 'pending') {
      filters['moderation_status'] = 'eq.pending';
    } else if (status == 'approved')
      filters['moderation_status'] = 'eq.approved';
    else if (status == 'sold')
      filters['is_sold'] = 'eq.true';
    return _supabase.fetch(
      _vehicles,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
  }

  @override
  Future<void> approveVehicle(String vehicleId) async {
    await _supabase.update(_vehicles, vehicleId, {
      'moderation_status': 'approved',
    });
  }

  @override
  Future<void> rejectVehicle(String vehicleId, String reason) async {
    await _supabase.update(_vehicles, vehicleId, {
      'moderation_status': 'rejected',
      'rejection_reason': reason,
    });
  }

  @override
  Future<void> markVehicleSold(String vehicleId) async {
    await _supabase.update(_vehicles, vehicleId, {
      'is_sold': true,
      'sold_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> featureVehicle(String vehicleId, bool featured) async {
    await _supabase.update(_vehicles, vehicleId, {'is_featured': featured});
  }

  @override
  Future<List<Map<String, dynamic>>> getVehicleInspections({
    String? status,
  }) async {
    return _supabase.fetch(
      _vehicleInsp,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getVehicleInquiries({
    String? vehicleId,
  }) async {
    return _supabase.fetch(
      _vehicleInq,
      filters: vehicleId != null ? {'vehicle_id': 'eq.$vehicleId'} : null,
      orderBy: 'created_at.desc',
    );
  }

  // Properties
  @override
  Future<List<Map<String, dynamic>>> getProperties({
    String? status,
    int page = 1,
    int limit = 50,
  }) async {
    final filters = <String, String>{};
    if (status == 'pending') {
      filters['moderation_status'] = 'eq.pending';
    } else if (status == 'approved')
      filters['moderation_status'] = 'eq.approved';
    else if (status == 'sold')
      filters['is_sold_or_rented'] = 'eq.true';
    return _supabase.fetch(
      _properties,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
  }

  @override
  Future<void> approveProperty(String propertyId) async {
    await _supabase.update(_properties, propertyId, {
      'moderation_status': 'approved',
    });
  }

  @override
  Future<void> rejectProperty(String propertyId, String reason) async {
    await _supabase.update(_properties, propertyId, {
      'moderation_status': 'rejected',
      'rejection_reason': reason,
    });
  }

  @override
  Future<void> markPropertySoldOrRented(String propertyId) async {
    await _supabase.update(_properties, propertyId, {
      'is_sold_or_rented': true,
    });
  }

  @override
  Future<void> featureProperty(String propertyId, bool featured) async {
    await _supabase.update(_properties, propertyId, {'is_featured': featured});
  }

  @override
  Future<List<Map<String, dynamic>>> getPropertyInquiries({
    String? propertyId,
  }) async {
    return _supabase.fetch(
      _propertyInq,
      filters: propertyId != null ? {'property_id': 'eq.$propertyId'} : null,
      orderBy: 'created_at.desc',
    );
  }

  // Jobs
  @override
  Future<List<Map<String, dynamic>>> getJobs({
    String? status,
    int page = 1,
    int limit = 50,
  }) async {
    return _supabase.fetch(
      _jobs,
      filters: status != null ? {'moderation_status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
  }

  @override
  Future<void> approveJob(String jobId) async {
    await _supabase.update(_jobs, jobId, {
      'moderation_status': 'approved',
      'status': 'active',
    });
  }

  @override
  Future<void> rejectJob(String jobId, String reason) async {
    await _supabase.update(_jobs, jobId, {
      'moderation_status': 'rejected',
      'rejection_reason': reason,
      'status': 'rejected',
    });
  }

  @override
  Future<void> featureJob(String jobId, bool featured) async {
    await _supabase.update(_jobs, jobId, {'is_featured': featured});
  }

  @override
  Future<List<Map<String, dynamic>>> getJobApplications({
    String? jobId,
    String? status,
  }) async {
    final filters = <String, String>{};
    if (jobId != null) filters['job_id'] = 'eq.$jobId';
    if (status != null) filters['status'] = 'eq.$status';
    return _supabase.fetch(
      _jobApps,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'applied_at.desc',
    );
  }

  // Job Seekers
  @override
  Future<List<Map<String, dynamic>>> getJobSeekers({
    String? status,
    int page = 1,
    int limit = 50,
  }) async {
    final filters = <String, String>{};
    if (status == 'featured') {
      filters['is_featured'] = 'eq.true';
    } else if (status == 'verified')
      filters['verification_level'] = 'eq.verified';
    else if (status == 'active')
      filters['is_active'] = 'eq.true';
    return _supabase.fetch(
      _seekers,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
  }

  @override
  Future<void> verifyJobSeeker(String seekerId) async {
    await _supabase.update(_seekers, seekerId, {
      'verification_level': 'verified',
      'is_verified_identity': true,
      'id_verified_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<void> featureJobSeeker(String seekerId, bool featured) async {
    await _supabase.update(_seekers, seekerId, {'is_featured': featured});
  }

  @override
  Future<void> blockJobSeeker(String seekerId) async {
    await _supabase.update(_seekers, seekerId, {'is_active': false});
  }

  // Employers
  @override
  Future<List<Map<String, dynamic>>> getEmployers({
    String? status,
    int page = 1,
    int limit = 50,
  }) async {
    final filters = <String, String>{};
    if (status == 'verified') {
      filters['is_verified'] = 'eq.true';
    } else if (status == 'unverified')
      filters['is_verified'] = 'eq.false';
    else if (status == 'featured')
      filters['is_featured'] = 'eq.true';
    else if (status == 'active')
      filters['is_active'] = 'eq.true';
    return _supabase.fetch(
      _employers,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
  }

  @override
  Future<void> verifyEmployer(String employerId) async {
    await _supabase.update(_employers, employerId, {
      'is_verified': true,
      'verified_at': DateTime.now().toIso8601String(),
      'verification_level': 'verified',
    });
  }

  @override
  Future<void> featureEmployer(String employerId, bool featured) async {
    await _supabase.update(_employers, employerId, {'is_featured': featured});
  }

  @override
  Future<void> blockEmployer(String employerId) async {
    await _supabase.update(_employers, employerId, {'is_active': false});
  }

  // Trust & Verification Center
  @override
  Future<List<Map<String, dynamic>>> getIdentityVerifications({
    String? status,
    String? type,
  }) async {
    final filters = <String, String>{};
    if (status != null) filters['verification_status'] = 'eq.$status';
    if (type != null) filters['verification_type'] = 'eq.$type';
    final rows = await _supabase.fetch(
      _idv,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
    );
    if (rows.isEmpty) return rows;

    // identity_verifications only stores document fields — reviewers also
    // need to see who they're reviewing (name/phone/email/photo), so batch
    // in the matching users rows rather than leaving those fields blank.
    final userIds = rows
        .map((r) => r['user_id'] as String?)
        .whereType<String>()
        .toSet()
        .toList();
    if (userIds.isEmpty) return rows;

    final users = await _supabase.fetch(
      _users,
      filters: {'id': 'in.(${userIds.join(',')})'},
      limit: userIds.length,
    );
    final usersById = {for (final u in users) u['id'] as String: u};

    return rows.map((r) {
      final user = usersById[r['user_id']];
      if (user == null) return r;
      return {
        ...r,
        'display_name': r['display_name'] ?? user['display_name'],
        'phone_number': r['phone_number'] ?? user['phone_number'],
        'email': r['email'] ?? user['email'],
        'photo_url': r['photo_url'] ?? user['photo_url'],
        'country_code': r['country_code'] ?? user['country_code'],
      };
    }).toList();
  }

  @override
  Future<void> approveVerification(String id, String notes, {required String userId, required String verificationType}) async {
    await _supabase.update(_idv, id, {
      'verification_status': 'verified',
      'review_notes': notes,
      'verified_at': DateTime.now().toIso8601String(),
    });
    // This is the step that was missing entirely: approving the submission
    // here is what should actually grant the trust badge — previously
    // nothing on this side ever touched public.users at all, while
    // id_verification_screen.dart granted the badge to itself on submit.
    if (verificationType == 'identity') {
      final submission = await _supabase.fetchOne(_idv, id);
      final docUrl = submission?['government_id_front_url'] as String?;
      await _supabase.update('users', userId, {
        'id_verified': true,
        if (docUrl != null && docUrl.isNotEmpty) 'national_id_url': docUrl,
      });
    } else if (verificationType == 'business') {
      await _supabase.update('users', userId, {'business_verified': true});
    } else if (verificationType == 'premium_trusted') {
      await _supabase.update('users', userId, {'premium_trusted': true});
    }
  }

  @override
  Future<void> rejectVerification(String id, String reason) async {
    await _supabase.update(_idv, id, {
      'verification_status': 'rejected',
      'rejection_reason': reason,
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getFraudReports({
    String? status,
    String? severity,
  }) async {
    final filters = <String, String>{};
    if (status != null) filters['status'] = 'eq.$status';
    if (severity != null) filters['severity'] = 'eq.$severity';
    return _supabase.fetch(
      _fraud,
      filters: filters.isNotEmpty ? filters : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<void> resolveFraudReport(
    String id,
    String status,
    String resolution,
  ) async {
    await _supabase.update(_fraud, id, {
      'status': status,
      'resolution': resolution,
      'reviewed_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getSubscriptionPlansEnhanced() async {
    return _supabase.fetch(_subPlans, orderBy: 'sort_order.asc');
  }

  @override
  Future<Map<String, dynamic>> getSubscriptionAnalytics({
    String? countryCode,
  }) async {
    final rows = await _supabase.fetch(
      '_rpc/get_subscription_analytics',
      filters: countryCode != null ? {'p_country_code': countryCode} : null,
    );
    if (rows.isNotEmpty) return rows.first;
    return {
      'mrr': 0,
      'arr': 0,
      'active_subscriptions': 0,
      'cancelled_subscriptions': 0,
      'trial_subscriptions': 0,
      'top_plan': 'N/A',
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getSellerWallets({String? userId}) async {
    return _supabase.fetch(
      _wallets,
      filters: userId != null ? {'user_id': 'eq.$userId'} : null,
      orderBy: 'total_earned.desc',
    );
  }

  @override
  Future<void> adjustWalletBalance(
    String walletId,
    double amount,
    String description,
  ) async {
    await _supabase.insert('wallet_transactions', {
      'wallet_id': walletId,
      'amount': amount,
      'description': description,
      'transaction_type': 'adjustment',
      'currency': 'MWK',
      'status': 'completed',
    });
  }

  // ═══ Social Commerce ──────────────────────────────────────
  static const _socialVideos = 'product_videos';
  static const _liveSessions = 'live_sessions';
  static const _storefronts = 'creator_storefronts';
  static const _coins = 'coin_transactions';
  static const _dailyRewards = 'daily_rewards';
  static const _referrals = 'referrals';
  static const _streaks = 'sales_streaks';
  static const _badges = 'achievement_badges';
  static const _tiers = 'seller_tiers';
  static const _leaderboard = 'seller_leaderboard';
  static const _interviews = 'interviews';
  static const _svcProfiles = 'service_profiles';
  static const _svcListings = 'service_listings';
  static const _svcBookings = 'service_bookings';
  static const _roleApprovals = 'role_approval_queue';

  @override
  Future<List<Map<String, dynamic>>> getSocialVideos({String? status}) async {
    return _supabase.fetch(
      _socialVideos,
      filters: status != null ? {'moderation_status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getLiveSessions({String? status}) async {
    return _supabase.fetch(
      _liveSessions,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getCreatorStorefronts() async {
    return _supabase.fetch(_storefronts, orderBy: 'total_followers.desc');
  }

  @override
  Future<void> approveVideo(String videoId) async {
    await _supabase.update(_socialVideos, videoId, {
      'moderation_status': 'approved',
    });
  }

  @override
  Future<void> rejectVideo(String videoId, String reason) async {
    await _supabase.update(_socialVideos, videoId, {
      'moderation_status': 'rejected',
      'caption': reason,
    });
  }

  @override
  Future<void> featureVideo(String videoId, bool featured) async {
    await _supabase.update(_socialVideos, videoId, {'is_featured': featured});
  }

  // ═══ Seller Growth ────────────────────────────────────────
  @override
  Future<List<Map<String, dynamic>>> getSellerTiers() async {
    return _supabase.fetch(_tiers, orderBy: 'sort_order.asc');
  }

  @override
  Future<List<Map<String, dynamic>>> getAchievementBadges() async {
    return _supabase.fetch(_badges, orderBy: 'sort_order.asc');
  }

  @override
  Future<List<Map<String, dynamic>>> getSellerLeaderboard({
    String? countryCode,
    String period = 'weekly',
  }) async {
    final filters = <String, String>{};
    if (countryCode != null) filters['country_code'] = 'eq.$countryCode';
    filters['period'] = 'eq.$period';
    return _supabase.fetch(
      _leaderboard,
      filters: filters,
      orderBy: 'rank.asc',
      limit: 50,
    );
  }

  @override
  Future<void> updateTier(String tierId, Map<String, dynamic> data) async {
    await _supabase.update(_tiers, tierId, data);
  }

  // ═══ Rewards & Gamification ───────────────────────────────
  @override
  Future<List<Map<String, dynamic>>> getCoinTransactions({
    String? userId,
  }) async {
    return _supabase.fetch(
      _coins,
      filters: userId != null ? {'user_id': 'eq.$userId'} : null,
      orderBy: 'created_at.desc',
      limit: 200,
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getDailyRewards() async {
    return _supabase.fetch(_dailyRewards, orderBy: 'day_number.asc');
  }

  @override
  Future<List<Map<String, dynamic>>> getReferrals({String? status}) async {
    return _supabase.fetch(
      _referrals,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getSalesStreaks() async {
    return _supabase.fetch(
      _streaks,
      orderBy: 'current_streak.desc',
      limit: 100,
    );
  }

  // ═══ Jobs Ecosystem ────────────────────────────────────────
  @override
  Future<List<Map<String, dynamic>>> getInterviews({String? status}) async {
    return _supabase.fetch(
      _interviews,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'scheduled_at.desc',
    );
  }

  // ═══ Services Ecosystem ────────────────────────────────────
  @override
  Future<List<Map<String, dynamic>>> getServiceProviders() async {
    return _supabase.fetch(_svcProfiles, orderBy: 'completed_jobs.desc');
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceListings({
    String? status,
  }) async {
    return _supabase.fetch(
      _svcListings,
      filters: status != null ? {'moderation_status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<List<Map<String, dynamic>>> getServiceBookings({
    String? status,
  }) async {
    return _supabase.fetch(
      _svcBookings,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  @override
  Future<void> verifyServiceProvider(String id) async {
    await _supabase.update(_svcProfiles, id, {'is_verified': true});
  }

  @override
  Future<void> approveServiceListing(String id) async {
    await _supabase.update(_svcListings, id, {
      'moderation_status': 'approved',
      'is_active': true,
    });
  }

  @override
  Future<void> rejectServiceListing(String id, String reason) async {
    // Note: service_listings has no rejection_reason column (unlike job_posts) —
    // add one via migration if you want to store/display the reason later.
    await _supabase.update(_svcListings, id, {
      'moderation_status': 'rejected',
      'is_active': false,
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getRoleApprovals({String? status}) async {
    return _supabase.fetch(
      _roleApprovals,
      filters: status != null ? {'status': 'eq.$status'} : null,
      orderBy: 'created_at.desc',
    );
  }

  // ─── Categories ────────────────────────────────────────────
  static const _categories = 'categories';
  @override
  Future<List<Map<String, dynamic>>> getCategories() async =>
      _supabase.fetch(_categories, orderBy: 'sort_order.asc');
  @override
  Future<void> createCategory(Map<String, dynamic> data) async {
    await _supabase.insert(_categories, data);
  }

  @override
  Future<void> updateCategory(String id, Map<String, dynamic> data) async {
    await _supabase.update(_categories, id, data);
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _supabase.delete(_categories, id);
  }

  // ─── Sponsored Products ────────────────────────────────────
  @override
  Future<List<Map<String, dynamic>>> getSponsoredProducts({
    int page = 1,
    int limit = 50,
  }) async {
    return _supabase.fetch(
      _products,
      filters: {'is_sponsored': 'eq.true'},
      orderBy: 'sponsored_priority.desc',
      limit: limit,
      offset: (page - 1) * limit,
    );
  }

  @override
  Future<void> sponsorProduct(
    String productId, {
    required int durationDays,
    required int priority,
    required bool byAdmin,
  }) async {
    await _supabase.update(_products, productId, {
      'is_sponsored': true,
      'sponsored_until': DateTime.now()
          .add(Duration(days: durationDays))
          .toIso8601String(),
      'sponsored_priority': priority,
      'sponsored_by_admin': byAdmin,
    });
  }

  @override
  Future<void> unsponsorProduct(String productId) async {
    await _supabase.update(_products, productId, {
      'is_sponsored': false,
      'sponsored_until': null,
      'sponsored_priority': 0,
      'sponsored_by_admin': false,
    });
  }

  @override
  Future<void> updateSponsoredPriority(String productId, int priority) async {
    await _supabase.update(_products, productId, {
      'sponsored_priority': priority,
    });
  }

  @override
  Future<void> setProductAdminStatus(
    String productId,
    String status, {
    String? reason,
  }) async {
    await _supabase.update(_products, productId, {
      'admin_status': status,
      if (reason != null) 'rejection_reason': reason,
    });
  }
}
