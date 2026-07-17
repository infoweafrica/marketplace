import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/domain/entities/product.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/presentation/providers/product_provider.dart';
import '../../data/recommendation_datasource.dart';
import '../../domain/recommendation_service.dart';

final recommendationDatasourceProvider = Provider<RecommendationDatasource>((ref) {
  return RecommendationDatasource();
});

final recommendationServiceProvider = Provider<RecommendationService>((ref) {
  final ds = ref.read(recommendationDatasourceProvider);
  return RecommendationService(ds);
});

class RecommendationState {
  final List<Product> trendingProducts;
  final List<Product> recommendedForYou;
  final List<Product> similarItems;
  final Map<String, List<Product>> crossCategoryRecs;
  final bool isLoading;
  final String? error;

  const RecommendationState({
    this.trendingProducts = const [],
    this.recommendedForYou = const [],
    this.similarItems = const [],
    this.crossCategoryRecs = const {},
    this.isLoading = false,
    this.error,
  });

  RecommendationState copyWith({
    List<Product>? trendingProducts,
    List<Product>? recommendedForYou,
    List<Product>? similarItems,
    Map<String, List<Product>>? crossCategoryRecs,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return RecommendationState(
      trendingProducts: trendingProducts ?? this.trendingProducts,
      recommendedForYou: recommendedForYou ?? this.recommendedForYou,
      similarItems: similarItems ?? this.similarItems,
      crossCategoryRecs: crossCategoryRecs ?? this.crossCategoryRecs,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class RecommendationNotifier extends StateNotifier<RecommendationState> {
  final RecommendationService _service;
  final Ref _ref;

  RecommendationNotifier(this._service, this._ref) : super(const RecommendationState());

  Future<void> loadTrending() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final ids = await _service.getRecommendations(userId: 'anonymous', section: 'home', targetType: 'product');
      final repo = _ref.read(productRepositoryProvider);
      final products = <Product>[];
      for (final id in ids.take(8)) {
        final p = await repo.getProductById(id);
        if (p != null) products.add(p);
      }
      state = state.copyWith(trendingProducts: products, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: userFacingMessage(e));
    }
  }

  Future<void> loadForYou(String userId) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final ids = await _service.getRecommendations(userId: userId, section: 'for_you', targetType: 'product');
      final repo = _ref.read(productRepositoryProvider);
      final products = <Product>[];
      for (final id in ids.take(8)) {
        final p = await repo.getProductById(id);
        if (p != null) products.add(p);
      }
      state = state.copyWith(recommendedForYou: products, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: userFacingMessage(e));
    }
  }

  Future<void> loadSimilar(String targetId, String targetType) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final ids = await _service.getSimilarItems(productId: targetId);
      final repo = _ref.read(productRepositoryProvider);
      final products = <Product>[];
      for (final id in ids.take(8)) {
        final p = await repo.getProductById(id);
        if (p != null) products.add(p);
      }
      state = state.copyWith(similarItems: products, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: userFacingMessage(e));
    }
  }

  Future<void> loadCrossCategory(String userId, String targetType) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final raw = await _service.getCrossCategoryRecommendations(categoryId: targetType);
      final repo = _ref.read(productRepositoryProvider);
      final result = <String, List<Product>>{};
      for (final entry in raw.entries) {
        final products = <Product>[];
        for (final id in entry.value.take(8)) {
          final p = await repo.getProductById(id);
          if (p != null) products.add(p);
        }
        if (products.isNotEmpty) {
          result[entry.key] = products;
        }
      }
      state = state.copyWith(crossCategoryRecs: result, isLoading: false);
    } catch (e) {
      state = state.copyWith(isLoading: false, error: userFacingMessage(e));
    }
  }
}

final recommendationProvider = StateNotifierProvider<RecommendationNotifier, RecommendationState>((ref) {
  final service = ref.read(recommendationServiceProvider);
  return RecommendationNotifier(service, ref);
});