import 'package:dio/dio.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';

class ProductLikesRepository {
  final SupabaseDatabaseDataSource _db;

  ProductLikesRepository({SupabaseDatabaseDataSource? db})
      : _db = db ?? SupabaseDatabaseDataSource(dio: Dio());

  static const _table = 'product_likes';
  static const _productsTable = 'products';

  /// Check if a user has liked a product
  Future<bool> hasLiked(String userId, String productId) async {
    try {
      final rows = await _db.fetch(
        _table,
        filters: {
          'user_id': 'eq.$userId',
          'product_id': 'eq.$productId',
        },
        limit: 1,
      );
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Like a product (returns true if inserted, false if already liked)
  Future<bool> likeProduct(String userId, String productId) async {
    try {
      await _db.insert(_table, {
        'user_id': userId,
        'product_id': productId,
        'created_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (_) {
      // Already liked or error
      return false;
    }
  }

  /// Unlike a product
  Future<bool> unlikeProduct(String userId, String productId) async {
    try {
      // Find the like record
      final rows = await _db.fetch(
        _table,
        filters: {
          'user_id': 'eq.$userId',
          'product_id': 'eq.$productId',
        },
        limit: 1,
      );
      if (rows.isEmpty) return false;
      final id = rows.first['id'] as String;
      await _db.delete(_table, id);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Toggle like/unlike (returns new state: true = liked, false = unliked)
  Future<bool> toggleLike(String userId, String productId) async {
    final liked = await hasLiked(userId, productId);
    if (liked) {
      await unlikeProduct(userId, productId);
      return false;
    } else {
      await likeProduct(userId, productId);
      return true;
    }
  }

  /// Get like count for a product
  Future<int> getLikeCount(String productId) async {
    try {
      return await _db.count(_table, filters: {
        'product_id': 'eq.$productId',
      });
    } catch (_) {
      return 0;
    }
  }

  /// Get all liked product IDs for a user
  Future<Set<String>> getUserLikedProductIds(String userId) async {
    try {
      final rows = await _db.fetch(
        _table,
        columns: ['product_id'],
        filters: {'user_id': 'eq.$userId'},
        limit: 1000,
      );
      return rows.map((r) => r['product_id'] as String).toSet();
    } catch (_) {
      return {};
    }
  }

  /// Get all liked products for a user (full data from products table)
  Future<List<Map<String, dynamic>>> getUserLikedProducts(String userId) async {
    try {
      // Fetch likes first, then get product IDs
      final likes = await _db.fetch(
        _table,
        columns: ['product_id'],
        filters: {'user_id': 'eq.$userId'},
        orderBy: 'created_at.desc',
        limit: 100,
      );
      if (likes.isEmpty) return [];

      final productIds = likes.map((l) => l['product_id'] as String).toList();

      // Fetch products by IDs
      // Build a comma-separated filter for multiple IDs
      final productRows = await _db.fetch(
        _productsTable,
        filters: {
          'id': 'in.(${productIds.join(',')})',
        },
        limit: 100,
      );
      return productRows;
    } catch (_) {
      return [];
    }
  }
}