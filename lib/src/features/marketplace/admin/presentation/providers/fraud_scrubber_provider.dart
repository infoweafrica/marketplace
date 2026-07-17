import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';

/// Fraud Scrubber Provider — Implements spec Section 5.2
///
/// Price Deviation Scanner: Monitors listing creation. If a user posts
/// a high-demand item at a price >60% below the running platform market
/// index value, the system flags the post automatically.
///
/// Spam Velocity Lock: If any unverified profile attempts to post more
/// than 5 listings within a 10-minute window, or blasts identical text
/// messages to more than 4 separate sellers, the backend auto-restricts
/// the account.

final fraudScrubberProvider = Provider<FraudScrubber>((ref) {
  // This provider requires SupabaseDatabaseDataSource to be available
  // Use ref.watch(supabaseDatabaseDataSourceProvider) in production
  throw UnimplementedError('Inject SupabaseDatabaseDataSource via provider');
});

class FraudScrubber {
  final SupabaseDatabaseDataSource _db;

  FraudScrubber({required SupabaseDatabaseDataSource db}) : _db = db;

  // ─── Price Deviation Scanner ───────────────────────────────

  /// Check if a newly created listing's price deviates >60% below
  /// market average for the same category/keyword.
  Future<FraudCheckResult> checkPriceDeviation({
    required String listingId,
    required String sellerId,
    required double listedPrice,
    required String categoryKeyword,
  }) async {
    try {
      final result = await _db.rpc(
        'check_price_deviation',
        params: {
          'p_listing_id': listingId,
          'p_seller_id': sellerId,
          'p_listed_price': listedPrice,
          'p_category_keyword': categoryKeyword,
        },
      );

      if (result == true) {
        return FraudCheckResult(
          isSuspicious: true,
          reason: 'Price deviates >60% below market average for "$categoryKeyword". Listing auto-flagged for review.',
          listingId: listingId,
        );
      }
      return FraudCheckResult(isSuspicious: false);
    } catch (e) {
      return FraudCheckResult(isSuspicious: false, error: 'Price check failed: $e');
    }
  }

  /// Get flagged price deviations for admin review
  Future<List<Map<String, dynamic>>> getPriceDeviationFlags({bool unresolvedOnly = true}) async {
    final filters = <String, String>{};
    if (unresolvedOnly) filters['is_resolved'] = 'eq.false';
    return _db.fetch('price_deviation_flags', filters: filters, orderBy: 'created_at.desc', limit: 100);
  }

  /// Resolve a price deviation flag
  Future<void> resolvePriceFlag({required String flagId, required String resolvedBy, bool approve = false}) async {
    await _db.update('price_deviation_flags', flagId, {
      'is_resolved': true,
      'resolved_by': resolvedBy,
      'resolved_at': DateTime.now().toIso8601String(),
    });
    if (approve) {
      final flag = await _db.fetchOne('price_deviation_flags', flagId, columns: ['listing_id']);
      if (flag != null) {
        final listingId = flag['listing_id'] as String;
        final listings = await _db.fetch('products', filters: {'id': 'eq.$listingId'}, columns: ['id'], limit: 1);
        if (listings.isNotEmpty) {
          await _db.update('products', listingId, {'moderation_status': 'active'});
        }
      }
    }
  }

  // ─── Spam Velocity Lock ────────────────────────────────────

  Future<SpamCheckResult> checkSpamVelocity({
    required String userId,
    required String eventType,
    int maxEvents = 5,
    int windowMinutes = 10,
  }) async {
    try {
      final result = await _db.rpc('check_spam_velocity', params: {
        'p_user_id': userId,
        'p_event_type': eventType,
        'p_max_events': maxEvents,
        'p_window_minutes': windowMinutes,
      });
      if (result == true) {
        return SpamCheckResult(
          isRestricted: true,
          reason: 'User exceeded $maxEvents $eventType events in $windowMinutes minutes.',
          userId: userId,
        );
      }
      return SpamCheckResult(isRestricted: false);
    } catch (e) {
      return SpamCheckResult(isRestricted: false, error: 'Spam check failed: $e');
    }
  }

  /// Check chat message spam (4+ identical messages in 10 min)
  Future<SpamCheckResult> checkChatSpam({required String userId, required String messageText}) async {
    final recentMessages = await _db.fetch(
      'messages',
      filters: {
        'sender_id': 'eq.$userId',
        'text_content': 'eq.$messageText',
      },
      columns: ['id'],
      limit: 10,
    );
    // Filter by created_at >= 10 min ago manually since PostgREST filters are limited
    final now = DateTime.now();
    final cutOff = now.subtract(const Duration(minutes: 10));
    final recent = recentMessages.where((m) {
      final createdAt = DateTime.tryParse(m['created_at']?.toString() ?? '');
      return createdAt != null && createdAt.isAfter(cutOff);
    }).toList();

    if (recent.length > 4) {
      // Auto-restrict: set verification_status to banned via update
      final userData = await _db.fetch('users', filters: {'id': 'eq.$userId'}, columns: ['id'], limit: 1);
      if (userData.isNotEmpty) {
        await _db.update('users', userId, {'verification_status': 'banned'});
      }
      return SpamCheckResult(
        isRestricted: true,
        reason: 'Identical message sent to >4 recipients in 10 minutes.',
        userId: userId,
      );
    }
    return SpamCheckResult(isRestricted: false);
  }

  /// Get velocity log for admin
  Future<List<Map<String, dynamic>>> getVelocityLog({String? userId, bool restrictedOnly = false}) async {
    final filters = <String, String>{};
    if (userId != null) filters['user_id'] = 'eq.$userId';
    if (restrictedOnly) filters['is_restricted'] = 'eq.true';
    return _db.fetch('spam_velocity_log', filters: filters, orderBy: 'created_at.desc', limit: 100);
  }

  /// Unrestrict (unban) a user
  Future<void> unrestrictUser(String userId) async {
    await _db.update('users', userId, {'verification_status': 'unverified'});
  }
}

/// Result from price deviation fraud check
class FraudCheckResult {
  final bool isSuspicious;
  final String? reason;
  final String? listingId;
  final String? error;

  const FraudCheckResult({
    required this.isSuspicious,
    this.reason,
    this.listingId,
    this.error,
  });
}

/// Result from spam velocity check
class SpamCheckResult {
  final bool isRestricted;
  final String? reason;
  final String? userId;
  final String? error;

  const SpamCheckResult({
    required this.isRestricted,
    this.reason,
    this.userId,
    this.error,
  });
}