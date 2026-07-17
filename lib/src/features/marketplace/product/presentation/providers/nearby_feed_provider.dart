import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/domain/entities/product.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/presentation/providers/product_provider.dart';

enum FeedSection { urgent, availableNow, nearbyFeed, justSold, trending }

class NearbyFeedFilters {
  final bool availableNow;
  final bool sellerOnline;
  final bool deliveryToday;
  final bool urgentSale;
  final bool lowestPrice;

  const NearbyFeedFilters({
    this.availableNow = false,
    this.sellerOnline = false,
    this.deliveryToday = false,
    this.urgentSale = false,
    this.lowestPrice = false,
  });

  bool get anyActive =>
      availableNow ||
      sellerOnline ||
      deliveryToday ||
      urgentSale ||
      lowestPrice;

  NearbyFeedFilters copyWith({
    bool? availableNow,
    bool? sellerOnline,
    bool? deliveryToday,
    bool? urgentSale,
    bool? lowestPrice,
  }) {
    return NearbyFeedFilters(
      availableNow: availableNow ?? this.availableNow,
      sellerOnline: sellerOnline ?? this.sellerOnline,
      deliveryToday: deliveryToday ?? this.deliveryToday,
      urgentSale: urgentSale ?? this.urgentSale,
      lowestPrice: lowestPrice ?? this.lowestPrice,
    );
  }

  NearbyFeedFilters toggle(String filter) {
    switch (filter) {
      case 'availableNow':
        return copyWith(availableNow: !availableNow);
      case 'sellerOnline':
        return copyWith(sellerOnline: !sellerOnline);
      case 'deliveryToday':
        return copyWith(deliveryToday: !deliveryToday);
      case 'urgentSale':
        return copyWith(urgentSale: !urgentSale);
      case 'lowestPrice':
        return copyWith(lowestPrice: !lowestPrice);
      default:
        return this;
    }
  }
}

class NearbyFeedState {
  final List<Product> urgentProducts;
  final List<Product> availableNowProducts;
  final List<Product> nearbyProducts;
  final List<Product> justSoldProducts;
  final List<Product> trendingProducts;
  final NearbyFeedFilters filters;
  final bool isLoading;
  final String? error;
  final int cartCount;
  final int unreadNotifications;
  final double sellerBalance;

  const NearbyFeedState({
    this.urgentProducts = const [],
    this.availableNowProducts = const [],
    this.nearbyProducts = const [],
    this.justSoldProducts = const [],
    this.trendingProducts = const [],
    this.filters = const NearbyFeedFilters(),
    this.isLoading = false,
    this.error,
    this.cartCount = 0,
    this.unreadNotifications = 0,
    this.sellerBalance = 0,
  });

  NearbyFeedState copyWith({
    List<Product>? urgentProducts,
    List<Product>? availableNowProducts,
    List<Product>? nearbyProducts,
    List<Product>? justSoldProducts,
    List<Product>? trendingProducts,
    NearbyFeedFilters? filters,
    bool? isLoading,
    String? error,
    int? cartCount,
    int? unreadNotifications,
    double? sellerBalance,
    bool clearError = false,
  }) {
    return NearbyFeedState(
      urgentProducts: urgentProducts ?? this.urgentProducts,
      availableNowProducts: availableNowProducts ?? this.availableNowProducts,
      nearbyProducts: nearbyProducts ?? this.nearbyProducts,
      justSoldProducts: justSoldProducts ?? this.justSoldProducts,
      trendingProducts: trendingProducts ?? this.trendingProducts,
      filters: filters ?? this.filters,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      cartCount: cartCount ?? this.cartCount,
      unreadNotifications: unreadNotifications ?? this.unreadNotifications,
      sellerBalance: sellerBalance ?? this.sellerBalance,
    );
  }

  List<Product> get filteredNearby {
    if (!filters.anyActive) return nearbyProducts;
    return nearbyProducts.where((p) {
      if (filters.availableNow && !p.pickupAvailableToday) return false;
      if (filters.sellerOnline && !p.sellerOnline) return false;
      if (filters.urgentSale && !p.isUrgent) return false;
      if (filters.lowestPrice && !p.isLowestPriceInArea) return false;
      return true;
    }).toList();
  }
}

class NearbyFeedNotifier extends StateNotifier<NearbyFeedState> {
  NearbyFeedNotifier() : super(const NearbyFeedState());

  Future<void> loadRealData(WidgetRef ref, String country) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final repository = ref.read(productRepositoryProvider);
      final products = await repository.getProducts(
        countryCode: country,
        limit: 50,
        sortBy: 'newest',
      );

      state = state.copyWith(
        urgentProducts: products.where((p) => p.isUrgent).toList(),
        availableNowProducts: products
            .where((p) => p.pickupAvailableToday)
            .toList(),
        nearbyProducts: products,
        justSoldProducts: products.take(5).toList(),
        trendingProducts: products.take(5).toList(),
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: userFacingMessage(e));
    }
  }

  void toggleFilter(String filter) {
    state = state.copyWith(filters: state.filters.toggle(filter));
  }

  void clearFilters() {
    state = state.copyWith(filters: const NearbyFeedFilters());
  }
}

final nearbyFeedNotifierProvider =
    StateNotifierProvider<NearbyFeedNotifier, NearbyFeedState>(
      (ref) => NearbyFeedNotifier(),
    );

final selectedAreaProvider = StateProvider<String>((ref) => 'Area 49');
