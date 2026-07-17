import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:weafrica_marketplace/src/core/storage/hive_boxes.dart';
import '../../domain/entities/product.dart';
import '../../domain/repositories/product_repository.dart';
import '../../data/repositories/product_repository_impl.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final supabase = SupabaseDatabaseDataSource(dio: Dio());
  return ProductRepositoryImpl(
    supabase,
    Connectivity(),
    Hive.box(HiveBoxes.productsBox),
    Hive.box(HiveBoxes.categoriesBox),
  );
});

final productsProvider = FutureProvider.family<List<Product>, ProductFilter>((
  ref,
  filter,
) async {
  final repository = ref.watch(productRepositoryProvider);
  return repository.getProducts(
    categoryId: filter.categoryId,
    searchQuery: filter.searchQuery,
    page: filter.page,
    limit: filter.limit,
    countryCode: filter.countryCode,
    sortBy: filter.sortBy,
    condition: filter.condition,
  );
});

final featuredProductsProvider = FutureProvider<List<Product>>((ref) {
  final repository = ref.watch(productRepositoryProvider);
  return repository.getFeaturedProducts(limit: 10);
});

final categoriesProvider = FutureProvider<List<ProductCategory>>((ref) {
  final repository = ref.watch(productRepositoryProvider);
  return repository.getCategories();
});

final productDetailProvider = FutureProvider.family<Product?, String>((
  ref,
  id,
) async {
  final repository = ref.watch(productRepositoryProvider);
  return repository.getProductById(id);
});

final cachedProductCountProvider = FutureProvider<int>((ref) {
  final repository = ref.watch(productRepositoryProvider);
  return repository.getCachedProductsCount();
});

/// Fires exactly once per product per visit (Riverpod caches by productId
/// until the provider is disposed) — the right shape for a view counter,
/// unlike a plain Future.microtask in build() which re-fires on every rebuild.
final productViewTrackedProvider =
    FutureProvider.autoDispose.family<void, String>((ref, productId) {
  return ref.read(productRepositoryProvider).incrementViewCount(productId);
});

final searchQueryProvider = StateProvider<String>((ref) => '');
final searchResultsProvider = FutureProvider.autoDispose
    .family<List<Product>, String>((ref, query) async {
      if (query.length < 2) return [];
      final repository = ref.watch(productRepositoryProvider);
      return repository.searchProducts(query);
    });

final sellerProductsProvider = FutureProvider.family<List<Product>, String>((
  ref,
  sellerId,
) async {
  final repository = ref.watch(productRepositoryProvider);
  return repository.getSellerProducts(sellerId);
});

class ProductFilter {
  final String? categoryId;
  final String? searchQuery;
  final int page;
  final int limit;
  final String? countryCode;
  final String? sortBy;
  final String? condition;

  const ProductFilter({
    this.categoryId,
    this.searchQuery,
    this.page = 1,
    this.limit = 20,
    this.countryCode,
    this.sortBy,
    this.condition,
  });

  ProductFilter copyWith({
    String? categoryId,
    String? searchQuery,
    int? page,
    int? limit,
    String? countryCode,
    String? sortBy,
    String? condition,
  }) {
    return ProductFilter(
      categoryId: categoryId ?? this.categoryId,
      searchQuery: searchQuery ?? this.searchQuery,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      countryCode: countryCode ?? this.countryCode,
      sortBy: sortBy ?? this.sortBy,
      condition: condition ?? this.condition,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductFilter &&
          categoryId == other.categoryId &&
          searchQuery == other.searchQuery &&
          page == other.page &&
          limit == other.limit &&
          countryCode == other.countryCode &&
          sortBy == other.sortBy;

  @override
  int get hashCode =>
      Object.hash(categoryId, searchQuery, page, limit, countryCode, sortBy);
}

final productFilterProvider = StateProvider<ProductFilter>(
  (ref) => const ProductFilter(),
);

final createProductProvider =
    FutureProvider.family<Product, Map<String, dynamic>>((ref, data) async {
      final repository = ref.watch(productRepositoryProvider);
      return repository.createProduct(
        name: data['name'] as String,
        description: data['description'] as String,
        price: (data['price'] as num).toDouble(),
        currency: data['currency'] as String? ?? 'MWK',
        imageUrls: (data['imageUrls'] as List<String>),
        categoryId: data['categoryId'] as String,
        categoryName: data['categoryName'] as String,
        stockQuantity: data['stockQuantity'] as int,
        location: data['location'] as String?,
      );
    });
