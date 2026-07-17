import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';

class ShareAnalytics {
  final int totalShares;
  final int linkClicks;

  const ShareAnalytics({this.totalShares = 0, this.linkClicks = 0});
}

/// Backs the "Share performance" numbers with real Supabase rows instead of
/// in-memory state that reset on every app restart and could never actually
/// detect a click (nothing was ever tracking whether a shared link got opened).
class ShareEventsRepository {
  final SupabaseDatabaseDataSource _db;
  ShareEventsRepository(this._db);

  static const _table = 'share_events';

  /// Records that a share action happened and returns the new row's id, so
  /// it can be embedded in the shared link as a `?ref=` param — that's what
  /// lets [recordClick] later attribute a click back to this specific share.
  Future<String> recordShare({
    required String productId,
    required String platform,
    String? sharedBy,
  }) async {
    final row = await _db.insert(_table, {
      'product_id': productId,
      'platform': platform,
      'shared_by': sharedBy,
      'created_at': DateTime.now().toIso8601String(),
    });
    return row['id'].toString();
  }

  /// Marks a specific share event as clicked — called when the app loads a
  /// product page carrying that event's id in the URL's `ref` query param.
  Future<void> recordClick(String shareEventId) async {
    try {
      await _db.update(_table, shareEventId, {
        'clicked_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      // Non-critical — never block the page load over a tracking write.
    }
  }

  Future<ShareAnalytics> fetchAnalytics(String productId) async {
    try {
      final rows = await _db.fetch(
        _table,
        filters: {'product_id': 'eq.$productId'},
        limit: 500,
      );
      final clicks = rows.where((r) => r['clicked_at'] != null).length;
      return ShareAnalytics(totalShares: rows.length, linkClicks: clicks);
    } catch (_) {
      return const ShareAnalytics();
    }
  }
}

final shareEventsRepositoryProvider = Provider<ShareEventsRepository>((ref) {
  return ShareEventsRepository(SupabaseDatabaseDataSource(dio: Dio()));
});

final shareAnalyticsProvider =
    FutureProvider.autoDispose.family<ShareAnalytics, String>((ref, productId) {
  return ref.read(shareEventsRepositoryProvider).fetchAnalytics(productId);
});

/// Fires exactly once per share-event id — marks that a shared link was
/// actually opened. Keyed by the event id (not productId) so revisiting a
/// different share of the same product still records its own click.
final shareClickTrackedProvider =
    FutureProvider.autoDispose.family<void, String>((ref, shareEventId) {
  return ref.read(shareEventsRepositoryProvider).recordClick(shareEventId);
});
