import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/admin_stats.dart';
import '../../domain/repositories/admin_repository.dart';
import '../../data/repositories/admin_repository_impl.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepositoryImpl(SupabaseDatabaseDataSource(dio: Dio()));
});

final adminStatsProvider = FutureProvider<AdminStats>((ref) {
  return ref.watch(adminRepositoryProvider).getDashboardStats();
});

final adminUsersProvider = FutureProvider.family<List<AdminUser>, String?>((
  ref,
  role,
) async {
  return ref.watch(adminRepositoryProvider).getUsers(role: role);
});

final adminSellersProvider = FutureProvider<List<AdminUser>>((ref) async {
  return ref.watch(adminRepositoryProvider).getUsers(role: 'seller');
});


final adminOrdersProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getOrders(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminPaymentsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getPayments();
  return list.cast<Map<String, dynamic>>();
});

final adminDisputesProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getDisputes(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminAdsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getAdvertisements(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminPromotionsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getPromotions(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminCountriesProvider = FutureProvider<List<AdminCountry>>((ref) async {
  return ref.watch(adminRepositoryProvider).getCountries();
});

final adminAnalyticsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      countryCode,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getAnalytics(countryCode: countryCode);
      return list.cast<Map<String, dynamic>>();
    });

final adminModQueueProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getModerationQueue(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminDriversProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getDrivers(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminDeliveriesProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getDeliveries(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminSubPlansProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getSubscriptionPlans();
  return list.cast<Map<String, dynamic>>();
});

final adminSubscriptionsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getSubscriptions(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminCouponsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, bool?>((
      ref,
      isActive,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getCoupons(isActive: isActive);
      return list.cast<Map<String, dynamic>>();
    });

final adminCouponRedemptionsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getCouponRedemptions();
      return list.cast<Map<String, dynamic>>();
    });

final adminRevenueProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      type,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getPlatformRevenue(type: type);
      return list.cast<Map<String, dynamic>>();
    });

final adminPayoutsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getSellerPayouts(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminWithdrawalsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getWithdrawals(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminCommissionsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getCommissions();
  return list.cast<Map<String, dynamic>>();
});

final adminPaymentOverviewProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  return ref.watch(adminRepositoryProvider).getPaymentOverview();
});

final adminPaymentSecurityProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      severity,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getPaymentSecurity(severity: severity);
      return list.cast<Map<String, dynamic>>();
    });

final adminPaymentAuditLogProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      action,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getPaymentAuditLog(action: action);
      return list.cast<Map<String, dynamic>>();
    });

final adminVehiclesProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getVehicles(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminPropertiesProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getProperties(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminProductsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getProducts(status: status, limit: 200);
      return list.cast<Map<String, dynamic>>();
    });

final adminVehicleInspectionsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getVehicleInspections(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminJobsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getJobs(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminJobApplicationsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      jobId,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getJobApplications(jobId: jobId);
      return list.cast<Map<String, dynamic>>();
    });

final adminJobSeekersProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getJobSeekers(status: status);
      return list.cast<Map<String, dynamic>>();
    });

final adminEmployersProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getEmployers(status: status);
      return list.cast<Map<String, dynamic>>();
    });

// ─── Trust & Verification Center ───────────────────────────
final adminIdentityVerificationsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getIdentityVerifications();
      return list.cast<Map<String, dynamic>>();
    });

final adminFraudReportsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getFraudReports();
  return list.cast<Map<String, dynamic>>();
});

final adminSellerWalletsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getSellerWallets();
  return list.cast<Map<String, dynamic>>();
});

// ─── Social Commerce ─────────────────────────────────────────
final adminSocialVideosProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getSocialVideos();
  return list.cast<Map<String, dynamic>>();
});

final adminLiveSessionsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getLiveSessions();
  return list.cast<Map<String, dynamic>>();
});

final adminCreatorStorefrontsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getCreatorStorefronts();
      return list.cast<Map<String, dynamic>>();
    });

// ─── Seller Growth ───────────────────────────────────────────
final adminSellerTiersProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getSellerTiers();
  return list.cast<Map<String, dynamic>>();
});

final adminAchievementBadgesProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getAchievementBadges();
      return list.cast<Map<String, dynamic>>();
    });

final adminSellerLeaderboardProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getSellerLeaderboard();
      return list.cast<Map<String, dynamic>>();
    });

// ─── Jobs Ecosystem ───────────────────────────────────────────
final adminInterviewsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String?>((
      ref,
      status,
    ) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getInterviews(status: status);
      return list.cast<Map<String, dynamic>>();
    });

// ─── Services Ecosystem ───────────────────────────────────────
final adminServiceProvidersProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getServiceProviders();
      return list.cast<Map<String, dynamic>>();
    });

final adminServiceListingsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) async {
    final repo = ref.watch(adminRepositoryProvider);
    final list = await repo.getServiceListings();
    return list.cast<Map<String, dynamic>>();
  },
);

final adminServiceBookingsProvider = FutureProvider<List<Map<String, dynamic>>>(
  (ref) async {
    final repo = ref.watch(adminRepositoryProvider);
    final list = await repo.getServiceBookings();
    return list.cast<Map<String, dynamic>>();
  },
);

final adminRoleApprovalsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getRoleApprovals();
  return list.cast<Map<String, dynamic>>();
});

// ─── Rewards & Gamification ──────────────────────────────────
final adminCoinTransactionsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getCoinTransactions();
      return list.cast<Map<String, dynamic>>();
    });

final adminDailyRewardsConfigProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getDailyRewards();
      return list.cast<Map<String, dynamic>>();
    });

final adminReferralsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getReferrals();
  return list.cast<Map<String, dynamic>>();
});

final adminSalesStreaksProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getSalesStreaks();
  return list.cast<Map<String, dynamic>>();
});

// ─── Categories ──────────────────────────────────────────────
final adminCategoriesProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  final repo = ref.watch(adminRepositoryProvider);
  final list = await repo.getCategories();
  return list.cast<Map<String, dynamic>>();
});

// ─── Sponsored Products ──────────────────────────────────────
final adminSponsoredProductsProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
      final repo = ref.watch(adminRepositoryProvider);
      final list = await repo.getSponsoredProducts();
      return list.cast<Map<String, dynamic>>();
    });
