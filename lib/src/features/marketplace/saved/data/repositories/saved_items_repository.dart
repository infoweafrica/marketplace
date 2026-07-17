import 'package:dio/dio.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';

class SavedItemsRepository {
  final SupabaseDatabaseDataSource _db;

  SavedItemsRepository({SupabaseDatabaseDataSource? db})
      : _db = db ?? SupabaseDatabaseDataSource(dio: Dio());

  static const _savedTable = 'saved_items';
  static const _likesTable = 'product_likes';
  static const _productsTable = 'products';

  /// Fetch saved items (backwards compat)
  Future<List<Map<String, dynamic>>> fetchSavedItems(String userId) async {
    try {
      return _db.fetch(
        _savedTable,
        filters: {'user_id': 'eq.$userId'},
        orderBy: 'created_at.desc',
        limit: 100,
      );
    } catch (_) {
      return [];
    }
  }

  /// Fetch liked product IDs
  Future<List<String>> fetchLikedProductIds(String userId) async {
    try {
      final rows = await _db.fetch(
        _likesTable,
        columns: ['product_id'],
        filters: {'user_id': 'eq.$userId'},
        orderBy: 'created_at.desc',
        limit: 200,
      );
      return rows.map((r) => r['product_id'] as String).toList();
    } catch (_) {
      return [];
    }
  }

  /// Fetch products by IDs (used for liked products display)
  Future<List<Map<String, dynamic>>> fetchProductsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    try {
      return _db.fetch(
        _productsTable,
        filters: {'id': 'in.(${ids.join(',')})'},
        limit: 200,
      );
    } catch (_) {
      return [];
    }
  }

  /// Whether this user already has this product saved.
  Future<bool> isSaved(String userId, String productId) async {
    try {
      final rows = await _db.fetch(
        _savedTable,
        filters: {'user_id': 'eq.$userId', 'product_id': 'eq.$productId'},
        limit: 1,
      );
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Save an item (backwards compat)
  Future<void> saveItem(String userId, Map<String, dynamic> data) async {
    try {
      await _db.insert(_savedTable, {
        ...data,
        'user_id': userId,
        'created_at': DateTime.now().toIso8601String(),
      });
    } catch (_) {
      // May already be saved
    }
  }

  /// Remove saved item
  Future<void> removeSavedItem(String userId, String productId) async {
    try {
      final rows = await _db.fetch(
        _savedTable,
        filters: {
          'user_id': 'eq.$userId',
          'product_id': 'eq.$productId',
        },
        limit: 1,
      );
      if (rows.isNotEmpty) {
        await _db.delete(_savedTable, rows.first['id'] as String);
      }
    } catch (_) {}
  }
}