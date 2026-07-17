import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/admin_stats.dart';
import 'admin_provider.dart';

// ─── Seller filter enum ────────────────────────────────────
enum SellerFilter {
  all,
  verified,
  pendingVerification,
  suspended,
  business,
  individual,
  topSellers,
  reportedSellers,
}

final sellerFilterProvider = StateProvider<SellerFilter>(
  (ref) => SellerFilter.all,
);

final sellerSearchProvider = StateProvider<String>((ref) => '');

final sellerPageProvider = StateProvider<int>((ref) => 0);

// ─── Seller Statistics Provider ────────────────────────────
final sellerStatsProvider = Provider<AdminStats?>((ref) {
  final statsAsync = ref.watch(adminStatsProvider);
  return statsAsync.valueOrNull;
});

// ─── Filtered sellers with search ─────────────────────────
final filteredSellersProvider =
    FutureProvider<List<AdminUser>>((ref) async {
  final repo = ref.watch(adminRepositoryProvider);
  final filter = ref.watch(sellerFilterProvider);
  final search = ref.watch(sellerSearchProvider);

  final allSellers = await repo.getUsers(role: 'seller');

  // Apply filter
  List<AdminUser> filtered;
  switch (filter) {
    case SellerFilter.all:
      filtered = allSellers;
      break;
    case SellerFilter.verified:
      filtered = allSellers
          .where((s) => s.isVerifiedSeller && !s.suspended)
          .toList();
      break;
    case SellerFilter.pendingVerification:
      filtered = allSellers
          .where(
            (s) =>
                !s.isVerifiedSeller &&
                s.kycStatus == 'pending' &&
                !s.suspended,
          )
          .toList();
      break;
    case SellerFilter.suspended:
      filtered = allSellers.where((s) => s.suspended).toList();
      break;
    case SellerFilter.business:
      filtered = allSellers
          .where((s) => s.sellerType == 'business' && !s.suspended)
          .toList();
      break;
    case SellerFilter.individual:
      filtered = allSellers
          .where((s) => s.sellerType == 'individual' && !s.suspended)
          .toList();
      break;
    case SellerFilter.topSellers:
      filtered = allSellers
          .where((s) => s.totalRevenueGenerated > 0 && !s.suspended)
          .toList()
        ..sort(
          (a, b) => b.totalRevenueGenerated.compareTo(a.totalRevenueGenerated),
        );
      break;
    case SellerFilter.reportedSellers:
      int totalReports(AdminUser s) =>
          s.scamReports +
          s.counterfeitReports +
          s.abuseReports +
          s.spamReports +
          s.fraudReports;
      filtered =
          allSellers.where((s) => totalReports(s) > 0).toList()
            ..sort((a, b) => totalReports(b).compareTo(totalReports(a)));
      break;
  }

  // Apply search
  if (search.isNotEmpty) {
    final q = search.toLowerCase();
    filtered =
        filtered.where((s) {
          return (s.displayName?.toLowerCase().contains(q) ?? false) ||
              (s.businessName?.toLowerCase().contains(q) ?? false) ||
              (s.phoneNumber.toLowerCase().contains(q)) ||
              (s.email?.toLowerCase().contains(q) ?? false) ||
              (s.district?.toLowerCase().contains(q) ?? false);
        }).toList();
  }

  return filtered;
});