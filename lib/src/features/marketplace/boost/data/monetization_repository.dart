import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:weafrica_marketplace/src/core/utils/vat_calculator.dart';
import 'package:weafrica_marketplace/src/features/marketplace/boost/domain/entities/monetization_product.dart';

/// Repository handling all monetization transactions:
/// - Individual ad upgrades (Spotlight, Urgent, Bump-Up)
/// - Merchant subscriptions (Silver, Gold)
/// - VAT-compliant financial ledger entries
class MonetizationRepository {
  final SupabaseDatabaseDataSource _db;

  MonetizationRepository({required SupabaseDatabaseDataSource db}) : _db = db;

  Future<List<Map<String, dynamic>>> fetchPricingConfig() async {
    return _db.fetch('pricing_config', filters: {'is_active': 'eq.true'}, orderBy: 'price_mwk', limit: 100);
  }

  Future<Map<String, dynamic>> processPurchase({
    required String userId,
    String? listingId,
    required MonetizationProduct product,
    required String gateway,
    required String gatewayReference,
  }) async {
    final data = await _db.rpc(
      'process_purchase_with_vat',
      params: {
        'p_user_id': userId,
        'p_listing_id': listingId,
        'p_gross_amount': product.priceMwk,
        'p_gateway': gateway,
        'p_gateway_ref': gatewayReference,
        'p_allocation': product.allocationEnum,
      },
    );

    return {
      'tx_id': data,
      'product': product.productKey,
      'gross_amount': product.priceMwk,
      'vat_component': VatCalculator.calculateVat(product.priceMwk),
      'net_revenue': VatCalculator.calculateNetRevenue(product.priceMwk),
    };
  }

  Future<Map<String, dynamic>> purchasePromotionalUpgrade({
    required String userId,
    required String listingId,
    required MonetizationProduct product,
    required String gateway,
    required String gatewayReference,
  }) async {
    return processPurchase(
      userId: userId,
      listingId: listingId,
      product: product,
      gateway: gateway,
      gatewayReference: gatewayReference,
    );
  }

  Future<Map<String, dynamic>> subscribeMerchantPlan({
    required String userId,
    required MonetizationProduct product,
    required String gateway,
    required String gatewayReference,
  }) async {
    if (!product.isSubscription) {
      throw ArgumentError('${product.productKey} is not a subscription product');
    }
    return processPurchase(
      userId: userId,
      product: product,
      gateway: gateway,
      gatewayReference: gatewayReference,
    );
  }

  Future<Map<String, dynamic>?> fetchActiveSubscription(String userId) async {
    final response = await _db.fetch(
      'merchant_subscriptions',
      filters: {
        'user_id': 'eq.$userId',
        'expires_at': 'gte.${DateTime.now().toIso8601String()}',
      },
      orderBy: 'expires_at.desc',
      limit: 1,
    );
    return response.isNotEmpty ? response.first : null;
  }

  Future<List<Map<String, dynamic>>> fetchTransactionHistory(String userId) async {
    return _db.fetch(
      'financial_ledger',
      filters: {'user_id': 'eq.$userId'},
      orderBy: 'processed_at.desc',
      limit: 50,
    );
  }

  Future<Map<String, dynamic>> generateVatReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final data = await _db.rpc(
      'generate_vat_report',
      params: {
        'p_start_date': startDate.toIso8601String().split('T').first,
        'p_end_date': endDate.toIso8601String().split('T').first,
      },
    );
    return Map<String, dynamic>.from(data as Map);
  }

  /// Grants a temporary boost for watching a rewarded ad — no money changes
  /// hands, so this deliberately bypasses `process_purchase_with_vat` and
  /// the financial ledger entirely (it must never appear in VAT reporting).
  Future<void> applyFreeAdBoost({
    required String listingId,
    Duration duration = const Duration(hours: 24),
  }) async {
    await _db.update('products', listingId, {
      'premium_status': 'spotlight',
      'premium_expires_at': DateTime.now().add(duration).toIso8601String(),
    });
  }

  /// Whether a listing already has an unexpired boost (paid or ad-earned),
  /// used to stop a seller from stacking free ad boosts back to back.
  Future<bool> hasActiveBoost(String listingId) async {
    final response = await _db.fetch(
      'products',
      filters: {'id': 'eq.$listingId'},
      columns: ['premium_status', 'premium_expires_at'],
      limit: 1,
    );
    if (response.isEmpty) return false;
    final status = response.first['premium_status']?.toString() ?? 'none';
    final expiresAt = response.first['premium_expires_at'] != null
        ? DateTime.tryParse(response.first['premium_expires_at'].toString())
        : null;
    return status != 'none' && expiresAt != null && expiresAt.isAfter(DateTime.now());
  }

  Future<bool> canUpgradeListing({
    required String userId,
    required String listingId,
  }) async {
    final response = await _db.fetch(
      'products',
      filters: {'id': 'eq.$listingId'},
      columns: ['seller_id', 'premium_status', 'moderation_status'],
      limit: 1,
    );
    if (response.isEmpty) return false;
    if (response.first['seller_id'] != userId) return false;
    if (response.first['moderation_status'] != 'active') return false;
    return true;
  }

  Future<int> getActiveListingCount(String userId) async {
    final response = await _db.fetch(
      'products',
      filters: {
        'seller_id': 'eq.$userId',
        'moderation_status': 'eq.active',
      },
      columns: ['id'],
      limit: 1000,
    );
    return response.length;
  }

  Future<bool> canCreateNewListing(String userId) async {
    final user = await _db.fetch(
      'users',
      filters: {'id': 'eq.$userId'},
      columns: ['max_active_listings'],
      limit: 1,
    );
    final maxListings = (user.isNotEmpty ? user.first['max_active_listings'] as int? : null) ?? 15;
    final currentCount = await getActiveListingCount(userId);
    return currentCount < maxListings;
  }
}