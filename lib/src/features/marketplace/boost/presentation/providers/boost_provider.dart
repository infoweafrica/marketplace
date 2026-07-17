import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:weafrica_marketplace/src/core/utils/vat_calculator.dart';
import '../../domain/entities/boost.dart';
import '../../domain/entities/monetization_product.dart';
import '../../data/boost_datasource.dart';
import '../../data/boost_repository.dart';
import '../../data/boost_repository_impl.dart';
import '../../data/monetization_repository.dart';
import 'package:weafrica_marketplace/src/features/marketplace/payments/presentation/providers/payment_provider.dart';

// ─── Repository Provider ─────────────────────────────────────
final monetizationRepositoryProvider = Provider<MonetizationRepository>((ref) {
  return MonetizationRepository(db: SupabaseDatabaseDataSource(dio: Dio()));
});

final boostRepositoryProvider = Provider<BoostRepository>((ref) {
  return BoostRepositoryImpl(
    BoostDataSource(dio: Dio()),
    ref.watch(paymentRepositoryProvider),
  );
});

// ─── Pricing Config Provider ─────────────────────────────────
final pricingConfigProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repo = ref.watch(monetizationRepositoryProvider);
  return repo.fetchPricingConfig();
});

// ─── Free Ad-Boost Eligibility ────────────────────────────────
final hasActiveBoostProvider =
    FutureProvider.autoDispose.family<bool, String>((ref, listingId) {
  final repo = ref.watch(monetizationRepositoryProvider);
  return repo.hasActiveBoost(listingId);
});

// ─── Active Boosts Provider (for sponsored feed system) ──────
final activeBoostsProvider = FutureProvider<List<Boost>>((ref) async {
  final repo = ref.watch(boostRepositoryProvider);
  return repo.getActiveBoosts();
});

// ─── Check if a target is boosted ────────────────────────────
final isBoostedProvider = Provider.family<bool, String>((ref, targetId) {
  final boosts = ref.watch(activeBoostsProvider).valueOrNull ?? const [];
  return boosts.any((b) => b.targetId == targetId && b.isCurrentlyActive);
});

// ─── Selected Product State ──────────────────────────────────
final selectedBoostProductProvider =
    StateProvider<MonetizationProduct?>((ref) => null);

// ─── Selected Payment Gateway State ──────────────────────────
final selectedPaymentGatewayProvider =
    StateProvider<String>((ref) => 'malipo');

// ─── Payment Processing State ────────────────────────────────
final paymentProcessingProvider = StateProvider<bool>((ref) => false);

// ─── Payment Success/Failure State ───────────────────────────
final paymentResultProvider =
    StateProvider<Map<String, dynamic>?>((ref) => null);

// ─── Active Subscription Provider ────────────────────────────
final activeSubscriptionProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((ref, userId) async {
  final repo = ref.watch(monetizationRepositoryProvider);
  return repo.fetchActiveSubscription(userId);
});

// ─── Transaction History Provider ────────────────────────────
final transactionHistoryProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>(
        (ref, userId) async {
  final repo = ref.watch(monetizationRepositoryProvider);
  return repo.fetchTransactionHistory(userId);
});

// ─── VAT Display Provider ────────────────────────────────────
final vatBreakdownProvider =
    Provider.family<Map<String, dynamic>, MonetizationProduct>(
        (ref, product) {
  final (vat, net) = VatCalculator.calculateSplit(product.priceMwk);
  return {
    'gross': product.priceMwk,
    'gross_formatted': VatCalculator.formatMwkDecimal(product.priceMwk),
    'vat': vat,
    'vat_formatted': VatCalculator.formatMwkDecimal(vat),
    'net': net,
    'net_formatted': VatCalculator.formatMwkDecimal(net),
  };
});

// ─── Listing Limit Provider ──────────────────────────────────
final listingLimitProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, userId) async {
  final repo = ref.watch(monetizationRepositoryProvider);
  final count = await repo.getActiveListingCount(userId);
  final canCreate = await repo.canCreateNewListing(userId);
  return {'active_count': count, 'can_create': canCreate};
});

// ─── Boost Controller ────────────────────────────────────────
class BoostController
    extends StateNotifier<AsyncValue<Map<String, dynamic>?>> {
  final MonetizationRepository _repo;
  BoostController(this._repo) : super(const AsyncValue.data(null));

  Future<void> purchaseUpgrade({
    required String userId,
    required String listingId,
    required MonetizationProduct product,
    required String gateway,
    required String gatewayReference,
  }) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repo.purchasePromotionalUpgrade(
        userId: userId,
        listingId: listingId,
        product: product,
        gateway: gateway,
        gatewayReference: gatewayReference,
      );
      state = AsyncValue.data(result);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> subscribe({
    required String userId,
    required MonetizationProduct product,
    required String gateway,
    required String gatewayReference,
  }) async {
    state = const AsyncValue.loading();
    try {
      final result = await _repo.subscribeMerchantPlan(
        userId: userId,
        product: product,
        gateway: gateway,
        gatewayReference: gatewayReference,
      );
      state = AsyncValue.data(result);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final boostControllerProvider =
    StateNotifierProvider<BoostController, AsyncValue<Map<String, dynamic>?>>(
        (ref) {
  final repo = ref.watch(monetizationRepositoryProvider);
  return BoostController(repo);
});