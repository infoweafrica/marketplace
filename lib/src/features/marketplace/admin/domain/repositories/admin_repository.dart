import '../entities/admin_stats.dart';

abstract class AdminRepository {
  Future<AdminStats> getDashboardStats();

  // Users
  Future<List<AdminUser>> getUsers({
    String? role,
    int page = 1,
    int limit = 50,
  });
  Future<void> updateUserRole(String userId, String role);

  // Sellers
  Future<List<AdminUser>> getSellers();
  Future<void> verifySeller(String sellerId);
  Future<void> approveSeller(String sellerId);
  Future<void> rejectSeller(String sellerId);
  Future<void> suspendUser(String userId, String reason);
  Future<void> unsuspendUser(String userId);
  Future<void> setUserMaxListings(String userId, int max);

  // Products
  Future<List<Map<String, dynamic>>> getProducts({
    int page = 1,
    int limit = 50,
    String? status,
  });
  Future<void> approveProduct(String productId);
  Future<void> rejectProduct(String productId, String reason);

  // Orders
  Future<List<Map<String, dynamic>>> getOrders({
    int page = 1,
    int limit = 50,
    String? status,
  });
  Future<void> resolveDispute(String orderId, String resolution);

  // Payments
  Future<List<Map<String, dynamic>>> getPayments({
    int page = 1,
    int limit = 50,
  });

  // Disputes
  Future<List<Map<String, dynamic>>> getDisputes({String? status});

  // Stats
  Future<int> getTotalUsers();
  Future<int> getTotalProducts();
  Future<int> getTotalOrders();

  // 1. Advertisements
  Future<List<Map<String, dynamic>>> getAdvertisements({
    String? status,
    String? countryCode,
  });
  Future<void> createAdvertisement(Map<String, dynamic> data);
  Future<void> approveAd(String adId);
  Future<void> rejectAd(String adId);
  Future<void> pauseAd(String adId);
  Future<void> resumeAd(String adId);

  // 2. Product Promotions
  Future<List<Map<String, dynamic>>> getPromotions({String? status});
  Future<void> createPromotion(Map<String, dynamic> data);
  Future<void> cancelPromotion(String promoId);

  // 3. Countries
  Future<List<AdminCountry>> getCountries();

  // 4. Analytics
  Future<List<Map<String, dynamic>>> getAnalytics({
    String? countryCode,
    int days = 7,
  });

  // 5. Moderation Queue
  Future<List<Map<String, dynamic>>> getModerationQueue({String? status});
  Future<void> approveModeration(String id, String moderatorNotes);
  Future<void> rejectModeration(String id, String moderatorNotes);
  Future<void> shadowbanItem(String targetType, String targetId, String reason);

  // 6. Drivers & Delivery
  Future<List<Map<String, dynamic>>> getDrivers({String? status});
  Future<List<Map<String, dynamic>>> getDeliveries({String? status});
  Future<void> activateDriver(String driverId);
  Future<void> deactivateDriver(String driverId);

  // 7. Subscriptions
  Future<List<Map<String, dynamic>>> getSubscriptionPlans();
  Future<List<Map<String, dynamic>>> getSubscriptions({String? status});
  Future<void> createSubscription(Map<String, dynamic> data);
  Future<void> updateSubscriptionPlan(
    String subId,
    String planId,
    String planName,
  );
  Future<void> renewSubscription(String subId, String newExpiresAt);
  Future<void> cancelSubscription(String subId);

  // 8. Notifications (admin broadcast)
  Future<void> sendAdminNotification({
    String? userId,
    required String title,
    required String body,
    String type = 'info',
    String category = 'general',
    String? actionId,
    String? actionType,
  });

  // 9. Coupons
  Future<List<Map<String, dynamic>>> getCoupons({bool? isActive});
  Future<List<Map<String, dynamic>>> getCouponRedemptions({String? couponId});
  Future<void> createCoupon(Map<String, dynamic> data);
  Future<void> toggleCoupon(String couponId, bool active);

  // 10. Revenue & Payouts
  Future<List<Map<String, dynamic>>> getPlatformRevenue({String? type});
  Future<List<Map<String, dynamic>>> getSellerPayouts({String? status});
  Future<List<Map<String, dynamic>>> getWithdrawals({String? status});
  Future<List<Map<String, dynamic>>> getCommissions();
  Future<void> processPayout(String payoutId);
  Future<void> approveWithdrawal(String withdrawalId);
  Future<void> rejectWithdrawal(String withdrawalId, String notes);
  Future<Map<String, dynamic>> getPaymentOverview({String? countryCode});

  // Payment Security
  Future<List<Map<String, dynamic>>> getPaymentSecurity({
    String? severity,
    String? status,
  });
  Future<void> resolveSecurityAlert(String id, String status, String notes);
  Future<List<Map<String, dynamic>>> getPaymentAuditLog({String? action});

  // Payments (Transactions)
  Future<void> verifyPayment(String paymentId);
  Future<void> markPaymentFailed(String paymentId, String reason);
  Future<void> refundPayment(String paymentId, String reason);

  // Vehicles
  Future<List<Map<String, dynamic>>> getVehicles({
    String? status,
    int page = 1,
    int limit = 50,
  });
  Future<void> approveVehicle(String vehicleId);
  Future<void> rejectVehicle(String vehicleId, String reason);
  Future<void> markVehicleSold(String vehicleId);
  Future<void> featureVehicle(String vehicleId, bool featured);
  Future<List<Map<String, dynamic>>> getVehicleInspections({String? status});
  Future<List<Map<String, dynamic>>> getVehicleInquiries({String? vehicleId});

  // Properties
  Future<List<Map<String, dynamic>>> getProperties({
    String? status,
    int page = 1,
    int limit = 50,
  });
  Future<void> approveProperty(String propertyId);
  Future<void> rejectProperty(String propertyId, String reason);
  Future<void> markPropertySoldOrRented(String propertyId);
  Future<void> featureProperty(String propertyId, bool featured);
  Future<List<Map<String, dynamic>>> getPropertyInquiries({String? propertyId});

  // Jobs
  Future<List<Map<String, dynamic>>> getJobs({
    String? status,
    int page = 1,
    int limit = 50,
  });
  Future<void> approveJob(String jobId);
  Future<void> rejectJob(String jobId, String reason);
  Future<void> featureJob(String jobId, bool featured);
  Future<List<Map<String, dynamic>>> getJobApplications({
    String? jobId,
    String? status,
  });

  // Job Seekers
  Future<List<Map<String, dynamic>>> getJobSeekers({
    String? status,
    int page = 1,
    int limit = 50,
  });
  Future<void> verifyJobSeeker(String seekerId);
  Future<void> featureJobSeeker(String seekerId, bool featured);
  Future<void> blockJobSeeker(String seekerId);

  // Employers
  Future<List<Map<String, dynamic>>> getEmployers({
    String? status,
    int page = 1,
    int limit = 50,
  });
  Future<void> verifyEmployer(String employerId);
  Future<void> featureEmployer(String employerId, bool featured);
  Future<void> blockEmployer(String employerId);

  // ─── Trust & Verification Center ──────────────────────
  Future<List<Map<String, dynamic>>> getIdentityVerifications({
    String? status,
    String? type,
  });
  Future<void> approveVerification(String id, String notes, {required String userId, required String verificationType});
  Future<void> rejectVerification(String id, String reason);
  Future<List<Map<String, dynamic>>> getFraudReports({
    String? status,
    String? severity,
  });
  Future<void> resolveFraudReport(String id, String status, String resolution);
  Future<List<Map<String, dynamic>>> getSubscriptionPlansEnhanced();
  Future<Map<String, dynamic>> getSubscriptionAnalytics({String? countryCode});
  Future<List<Map<String, dynamic>>> getSellerWallets({String? userId});
  Future<void> adjustWalletBalance(
    String walletId,
    double amount,
    String description,
  );

  // ─── Social Commerce ────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getSocialVideos({String? status});
  Future<List<Map<String, dynamic>>> getLiveSessions({String? status});
  Future<List<Map<String, dynamic>>> getCreatorStorefronts();
  Future<void> approveVideo(String videoId);
  Future<void> rejectVideo(String videoId, String reason);
  Future<void> featureVideo(String videoId, bool featured);

  // ─── Seller Growth ─────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getSellerTiers();
  Future<List<Map<String, dynamic>>> getAchievementBadges();
  Future<List<Map<String, dynamic>>> getSellerLeaderboard({
    String? countryCode,
    String period = 'weekly',
  });
  Future<void> updateTier(String tierId, Map<String, dynamic> data);

  // ─── Rewards & Gamification ────────────────────────────────
  Future<List<Map<String, dynamic>>> getCoinTransactions({String? userId});
  Future<List<Map<String, dynamic>>> getDailyRewards();
  Future<List<Map<String, dynamic>>> getReferrals({String? status});
  Future<List<Map<String, dynamic>>> getSalesStreaks();

  // ─── Jobs Ecosystem ────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getInterviews({String? status});

  // ─── Services Ecosystem ────────────────────────────────────
  Future<List<Map<String, dynamic>>> getServiceProviders();
  Future<List<Map<String, dynamic>>> getServiceListings({String? status});
  Future<List<Map<String, dynamic>>> getServiceBookings({String? status});
  Future<void> verifyServiceProvider(String id);
  Future<void> approveServiceListing(String id);
  Future<void> rejectServiceListing(String id, String reason);
  Future<List<Map<String, dynamic>>> getRoleApprovals({String? status});

  // ─── Categories ────────────────────────────────────────────
  Future<List<Map<String, dynamic>>> getCategories();
  Future<void> createCategory(Map<String, dynamic> data);
  Future<void> updateCategory(String id, Map<String, dynamic> data);
  Future<void> deleteCategory(String id);

  // ─── Sponsored Products ────────────────────────────────────
  Future<List<Map<String, dynamic>>> getSponsoredProducts({
    int page = 1,
    int limit = 50,
  });
  Future<void> sponsorProduct(
    String productId, {
    required int durationDays,
    required int priority,
    required bool byAdmin,
  });
  Future<void> unsponsorProduct(String productId);
  Future<void> updateSponsoredPriority(String productId, int priority);
  Future<void> setProductAdminStatus(
    String productId,
    String status, {
    String? reason,
  });
}
