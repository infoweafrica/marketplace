import 'dart:convert';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:weafrica_marketplace/src/core/constants/app_constants.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../models/product_model.dart';

class ProductRepositoryImpl implements ProductRepository {
  final SupabaseDatabaseDataSource _supabase;
  final Connectivity _connectivity;
  final Box _productsBox;
  final Box _categoriesBox;

  ProductRepositoryImpl(
    this._supabase,
    this._connectivity,
    this._productsBox,
    this._categoriesBox,
  );

  static const String _productsTable = 'products';
  static const String _categoriesTable = 'categories';

  @override
  Future<List<Product>> getProducts({
    String? categoryId,
    String? searchQuery,
    int page = 1,
    int limit = 20,
    String? countryCode,
    String? sortBy,
    String? condition,
  }) async {
    final isOnline = await _isOnline;

    if (isOnline) {
      try {
        final filters = <String, String>{'is_available': 'eq.true', 'is_deleted': 'eq.false'};
        if (categoryId != null && categoryId.isNotEmpty) {
          filters['category_id'] = 'eq.$categoryId';
        }
        if (countryCode != null) {
          filters['country_code'] = 'eq.$countryCode';
        }
        if (condition != null && condition.isNotEmpty) {
          filters['condition'] = 'ilike.*$condition*';
          filters['category_id'] = 'neq.property';
        }

        final orderBy = sortBy == 'price_asc'
            ? 'price.asc'
            : sortBy == 'price_desc'
            ? 'price.desc'
            : sortBy == 'newest'
            ? 'created_at.desc'
            : sortBy == 'popular'
            ? 'review_count.desc.nullslast'
            : 'created_at.desc';

        final rows = await _supabase.fetch(
          _productsTable,
          filters: filters,
          orderBy: orderBy,
          limit: limit,
          offset: (page - 1) * limit,
        );

        final products = rows.map((row) => ProductModel.fromJson(row)).toList();

        for (final product in products) {
          product.cachedAt = DateTime.now();
          final json = product.toJson();
          json['cached_at'] = product.cachedAt!.toIso8601String();
          await _productsBox.put(product.id, jsonEncode(json));
        }

        if (searchQuery != null && searchQuery.isNotEmpty) {
          final lowerQuery = searchQuery.toLowerCase();
          return products
              .where(
                (p) =>
                    p.name.toLowerCase().contains(lowerQuery) ||
                    p.description.toLowerCase().contains(lowerQuery),
              )
              .map((p) => p.toEntity())
              .toList();
        }

        return products.map((p) => p.toEntity()).toList();
      } catch (e) {
print("PRODUCT FETCH ERROR: $e");
return _getCachedProducts(
          categoryId: categoryId,
          query: searchQuery,
          countryCode: countryCode,
          condition: condition,
          sortBy: sortBy,
          limit: limit,
        );
      }
    } else {
      return _getCachedProducts(
        categoryId: categoryId,
        query: searchQuery,
        countryCode: countryCode,
        sortBy: sortBy,
        limit: limit,
      );
    }
  }

  @override
  Future<Product?> getProductById(String id) async {
    final cached = _getCachedProductById(id);
    if (cached != null && await _isOnline) {
      _refreshProduct(id);
      return cached;
    }

    if (await _isOnline) {
      try {
        final row = await _supabase.fetchOne(_productsTable, id);
        if (row == null) return cached;

        final product = ProductModel.fromJson(row);
        product.cachedAt = DateTime.now();
        final json = product.toJson();
        json['cached_at'] = product.cachedAt!.toIso8601String();
        await _productsBox.put(id, jsonEncode(json));
        return product.toEntity();
      } catch (e) {
        return cached;
      }
    }

    return cached;
  }

  @override
  Future<List<Product>> getFeaturedProducts({int limit = 10}) async {
    return getProducts(limit: limit, sortBy: 'popular');
  }

  @override
  Future<List<ProductCategory>> getCategories() async {
    if (await _isOnline) {
      try {
        final rows = await _supabase.fetch(
          _categoriesTable,
          orderBy: 'sort_order.asc',
          limit: 50,
        );
        final categories = rows
            .map((row) => CategoryModel.fromJson(row))
            .toList();

        for (final cat in categories) {
          await _categoriesBox.put(
            cat.id,
            jsonEncode({
              'id': cat.id,
              'name': cat.name,
              'icon_url': cat.iconUrl,
              'description': cat.description,
              'product_count': cat.productCount,
              'sort_order': cat.sortOrder,
            }),
          );
        }

        return categories.map((c) => c.toEntity()).toList();
      } catch (e) {
        return _getCachedCategories();
      }
    }
    return _getCachedCategories();
  }

  @override
  Future<List<Product>> getSellerProducts(
    String sellerId, {
    int page = 1,
    int limit = 20,
  }) async {
    if (await _isOnline) {
      try {
        final rows = await _supabase.fetch(
          _productsTable,
          filters: {'seller_id': 'eq.$sellerId', 'is_deleted': 'eq.false'},
          orderBy: 'created_at.desc',
          limit: limit,
          offset: (page - 1) * limit,
        );
        return rows
            .map((row) => ProductModel.fromJson(row).toEntity())
            .toList();
      } catch (e) {
print("PRODUCT FETCH ERROR: $e");
return _getCachedProducts(sellerId: sellerId);
      }
    }
    return _getCachedProducts(sellerId: sellerId);
  }

  @override
  Future<List<Product>> searchProducts(String query, {int limit = 20}) async {
    if (query.length < AppConstants.minSearchLength) return [];
    if (await _isOnline) return getProducts(searchQuery: query, limit: limit);
    return _getCachedProducts(query: query, limit: limit);
  }

  @override
  Future<Product> createProduct({
    required String name,
    required String description,
    required double price,
    required String currency,
    required List<String> imageUrls,
    required String categoryId,
    required String categoryName,
    required int stockQuantity,
    String? location,
  }) async {
    final isOnline = await _isOnline;
    if (!isOnline) {
      throw NetworkException(
        message: 'You must be online to create a product.',
      );
    }

    final row = await _supabase.insert(_productsTable, {
      'name': name,
      'description': description,
      'price': price,
      'currency': currency,
      'image_urls': imageUrls,
      'category_id': categoryId,
      'category_name': categoryName,
      'stock_quantity': stockQuantity,
      'location': location,
      'country_code': 'MW',
      'seller_id': '',
      'seller_name': '',
      'is_available': true,
      'review_count': 0,
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });

    final product = ProductModel.fromJson(row);
    product.cachedAt = DateTime.now();
    final json = product.toJson();
    json['cached_at'] = product.cachedAt!.toIso8601String();
    await _productsBox.put(product.id, jsonEncode(json));

    return product.toEntity();
  }

  @override
  Future<Product> updateProduct({
    required String id,
    String? name,
    String? description,
    double? price,
    List<String>? imageUrls,
    String? categoryId,
    String? categoryName,
    int? stockQuantity,
    bool? isAvailable,
    DateTime? expiresAt,
    bool? autoRenewed,
  }) async {
    final isOnline = await _isOnline;
    if (!isOnline) {
      throw NetworkException(
        message: 'You must be online to update a product.',
      );
    }

    final updates = <String, dynamic>{
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (name != null) updates['name'] = name;
    if (description != null) updates['description'] = description;
    if (price != null) updates['price'] = price;
    if (imageUrls != null) updates['image_urls'] = imageUrls;
    if (categoryId != null) updates['category_id'] = categoryId;
    if (categoryName != null) updates['category_name'] = categoryName;
    if (stockQuantity != null) updates['stock_quantity'] = stockQuantity;
    if (isAvailable != null) updates['is_available'] = isAvailable;
    if (expiresAt != null) updates['expires_at'] = expiresAt.toIso8601String();
    if (autoRenewed != null) updates['auto_renewed'] = autoRenewed;

    final row = await _supabase.update(_productsTable, id, updates);
    final product = ProductModel.fromJson(row);
    product.cachedAt = DateTime.now();
    final json = product.toJson();
    json['cached_at'] = product.cachedAt!.toIso8601String();
    await _productsBox.put(id, jsonEncode(json));

    return product.toEntity();
  }

  @override
  Future<void> deleteProduct(String id) async {
    final isOnline = await _isOnline;
    if (!isOnline) {
      throw NetworkException(
        message: 'You must be online to delete a product.',
      );
    }
    await _supabase.update(_productsTable, id, {
      'is_deleted': true,
    });
    await _productsBox.delete(id);
  }

  @override
  Future<int> getCachedProductsCount() async => _productsBox.length;

  @override
  Future<void> incrementViewCount(String productId) async {
    try {
      await _supabase.rpc('increment_product_counter', params: {
        'p_product_id': productId,
        'p_column': 'view_count',
      });
    } catch (_) {
      // Non-critical — never let a counter failure break the page.
    }
  }

  @override
  Future<void> incrementShareCount(String productId) async {
    try {
      await _supabase.rpc('increment_product_counter', params: {
        'p_product_id': productId,
        'p_column': 'share_count',
      });
    } catch (_) {
      // Non-critical — never let a counter failure break sharing.
    }
  }

  // -- Private helpers --

  Future<bool> get _isOnline async {
    final results = await _connectivity.checkConnectivity();
    return !results.contains(ConnectivityResult.none);
  }

  Product? _getCachedProductById(String id) {
    final raw = _productsBox.get(id);
    if (raw == null) return null;
    try {
      if (raw is String) {
        return ProductModel.fromJson(
          jsonDecode(raw) as Map<String, dynamic>,
        ).toEntity();
      }
    } catch (_) {}
    return null;
  }

  List<Product> _getCachedProducts({
    String? categoryId,
    String? query,
    String? countryCode,
    String? sellerId,
    String? condition,
    String? sortBy,
    int limit = 20,
  }) {
    var products = <Product>[];
    for (final key in _productsBox.keys) {
      final raw = _productsBox.get(key);
      if (raw == null) continue;
      try {
        if (raw is String) {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          final model = ProductModel.fromJson(map);
          model.cachedAt = map['cached_at'] != null
              ? DateTime.tryParse(map['cached_at'] as String)
              : null;
          products.add(model.toEntity());
        }
      } catch (_) {
        continue;
      }
    }

    if (categoryId != null && categoryId.isNotEmpty) {
      products = products.where((p) => p.categoryId == categoryId).toList();
    }
    if (countryCode != null) {
      products = products.where((p) => p.countryCode == countryCode).toList();
    }
    if (sellerId != null) {
      products = products.where((p) => p.sellerId == sellerId).toList();
    }
    if (condition != null && condition.isNotEmpty) {
      final c = condition.toLowerCase();
      products = products.where((p) =>
        p.condition.toLowerCase().contains(c) &&
        p.categoryId != 'property'
      ).toList();
    }
    if (query != null && query.isNotEmpty) {
      final lowerQuery = query.toLowerCase();
      products = products
          .where(
            (p) =>
                p.name.toLowerCase().contains(lowerQuery) ||
                p.description.toLowerCase().contains(lowerQuery),
          )
          .toList();
    }

    if (sortBy == 'price_asc') {
      products.sort((a, b) => a.price.compareTo(b.price));
    } else if (sortBy == 'price_desc') {
      products.sort((a, b) => b.price.compareTo(a.price));
    } else {
      products.sort(
        (a, b) => (b.cachedAt ?? DateTime(2000)).compareTo(
          a.cachedAt ?? DateTime(2000),
        ),
      );
    }

    return products.take(limit).toList();
  }

  List<ProductCategory> _getCachedCategories() {
    final categories = <ProductCategory>[];
    for (final key in _categoriesBox.keys) {
      final raw = _categoriesBox.get(key);
      if (raw == null) continue;
      try {
        if (raw is String) {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          categories.add(CategoryModel.fromJson(map).toEntity());
        }
      } catch (_) {
        continue;
      }
    }
    categories.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return categories;
  }

  Future<void> _refreshProduct(String id) async {
    try {
      final row = await _supabase.fetchOne(_productsTable, id);
      if (row != null) {
        final product = ProductModel.fromJson(row);
        product.cachedAt = DateTime.now();
        final json = product.toJson();
        json['cached_at'] = product.cachedAt!.toIso8601String();
        await _productsBox.put(id, jsonEncode(json));
      }
    } catch (_) {}
  }
}
