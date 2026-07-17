import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';

/// Saved Alerts Repository — Implements spec's Search Retention Engine
///
/// Allows users to save search queries and receive push notifications
/// when new listings match their saved search criteria.
class SavedAlertsRepository {
  final SupabaseDatabaseDataSource _db;

  SavedAlertsRepository({required SupabaseDatabaseDataSource db}) : _db = db;

  /// Create a new saved alert
  Future<Map<String, dynamic>> createAlert({
    required String userId,
    required String searchQuery,
    String? categoryFilter,
    String? districtFilter,
  }) async {
    return _db.insert('saved_alerts', {
      'user_id': userId,
      'search_query': searchQuery,
      'category_filter': categoryFilter,
      'district_filter': districtFilter,
      'is_active': true,
    });
  }

  /// Fetch all active alerts for a user
  Future<List<Map<String, dynamic>>> fetchUserAlerts(String userId) async {
    return _db.fetch(
      'saved_alerts',
      filters: {'user_id': 'eq.$userId', 'is_active': 'eq.true'},
      orderBy: 'created_at.desc',
      limit: 100,
    );
  }

  /// Toggle alert active/inactive
  Future<void> toggleAlert(String alertId, bool isActive) async {
    await _db.update('saved_alerts', alertId, {'is_active': isActive});
  }

  /// Delete a saved alert
  Future<void> deleteAlert(String alertId) async {
    await _db.delete('saved_alerts', alertId);
  }

  /// Check for new listings matching a saved alert via keyword search
  Future<List<Map<String, dynamic>>> checkAlertMatches({
    required String searchQuery,
    String? categoryFilter,
    String? districtFilter,
    DateTime? since,
  }) async {
    final filters = <String, String>{
      'moderation_status': 'eq.active',
      'or': '(name.ilike.%$searchQuery%,description.ilike.%$searchQuery%)',
    };
    if (categoryFilter != null) filters['category_name'] = 'eq.$categoryFilter';
    if (districtFilter != null) filters['district'] = 'eq.$districtFilter';

    final results = await _db.fetch(
      'products',
      filters: filters,
      orderBy: 'created_at.desc',
      limit: 50,
    );

    if (since != null) {
      return results.where((item) {
        final createdAt = DateTime.tryParse(item['created_at']?.toString() ?? '');
        return createdAt != null && createdAt.isAfter(since);
      }).toList();
    }
    return results;
  }
}