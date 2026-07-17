import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';

/// Market insights state for seller heat map
class MarketInsightsState {
  final List<Map<String, dynamic>> hotZones;
  final List<Map<String, dynamic>> trendingCategories;
  final Map<String, dynamic>? productInsight;
  final bool isLoading;
  final String? error;

  const MarketInsightsState({
    this.hotZones = const [],
    this.trendingCategories = const [],
    this.productInsight,
    this.isLoading = false,
    this.error,
  });

  MarketInsightsState copyWith({
    List<Map<String, dynamic>>? hotZones,
    List<Map<String, dynamic>>? trendingCategories,
    Map<String, dynamic>? productInsight,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return MarketInsightsState(
      hotZones: hotZones ?? this.hotZones,
      trendingCategories: trendingCategories ?? this.trendingCategories,
      productInsight: productInsight ?? this.productInsight,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class MarketInsightsNotifier extends StateNotifier<MarketInsightsState> {
  final SupabaseDatabaseDataSource _dataSource;

  MarketInsightsNotifier(this._dataSource) : super(const MarketInsightsState());

  Future<void> loadInsights({String country = 'MW', String area = ''}) async {
    state = state.copyWith(isLoading: true);

    try {
      // Fetch real product counts by category (hot zones = categories with most listings)
      final raw = await _dataSource.fetch(
        'products',
        columns: ['category', 'location'],
        orderBy: 'created_at.desc',
        limit: 200,
      );

      // Build hot zones: group by (location, category) and count
      final zoneCounts = <String, Map<String, int>>{};
      final catCounts = <String, int>{};

      for (final p in raw) {
        final loc = (p['location'] as String?) ?? 'Unknown';
        final cat = (p['category'] as String?) ?? 'General';
        zoneCounts.putIfAbsent(loc, () => {});
        zoneCounts[loc]![cat] = (zoneCounts[loc]![cat] ?? 0) + 1;
        catCounts[cat] = (catCounts[cat] ?? 0) + 1;
      }

      // Sort zones by total listings descending, take top 5
      final zoneEntries = zoneCounts.entries.toList()
        ..sort((a, b) {
          final aTotal = a.value.values.fold<int>(0, (s, v) => s + v);
          final bTotal = b.value.values.fold<int>(0, (s, v) => s + v);
          return bTotal.compareTo(aTotal);
        });

      final hotZones = zoneEntries.take(5).expand((entry) {
        final loc = entry.key;
        final topCat = entry.value.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        if (topCat.isEmpty) return <Map<String, dynamic>>[];
        final best = topCat.first;
        return [
          {
            'area': loc,
            'category': best.key,
            'count': entry.value.values.fold<int>(0, (s, v) => s + v),
            'emoji': _categoryEmoji(best.key),
          },
        ];
      }).toList();

      // Build trending categories from real counts
      final catEntries = catCounts.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      final trending = catEntries.take(5).map((e) {
        return {
          'category': e.key,
          'demand_change': 0.0,
          'best_time': _bestTimeFor(e.key),
          'avg_price': 0,
          'price_change': 0.0,
          'view_multiplier': (e.value / 5).clamp(1.0, 5.0),
        };
      }).toList();

      state = state.copyWith(
        hotZones: hotZones,
        trendingCategories: trending,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: userFacingMessage(e));
    }
  }

  Future<void> loadProductInsight({
    required String productId,
    required String productName,
    required String category,
    required double price,
  }) async {
    try {
      // Get similar products in the same category
      final similar = await _dataSource.fetch(
        'products',
        columns: ['price', 'category'],
        filters: {'category': 'eq.$category'},
        limit: 50,
      );

      final prices = similar
          .map((p) => (p['price'] as num?)?.toDouble() ?? 0.0)
          .where((p) => p > 0)
          .toList();

      if (prices.isEmpty) {
        state = state.copyWith(productInsight: null);
        return;
      }

      prices.sort();
      final avg = prices.reduce((a, b) => a + b) / prices.length;
      final lowest = prices.first;
      final suggestion = price > avg
          ? 'Lower to ${_formatPrice(avg)} for faster sale'
          : 'Your price is competitive';

      state = state.copyWith(
        productInsight: {
          'name': productName,
          'your_price': price,
          'market_avg': avg,
          'market_lowest': lowest,
          'nearby_demand': prices.length,
          'suggestion': suggestion,
          'search_terms': [category],
        },
      );
    } catch (e) {
      state = state.copyWith(error: userFacingMessage(e));
    }
  }

  String _categoryEmoji(String category) {
    switch (category.toLowerCase()) {
      case 'phones & tablets':
        return '\u{1F4F1}';
      case 'vehicles':
        return '\u{1F697}';
      case 'furniture':
        return '\u{1FA91}';
      case 'electronics':
        return '\u{1F4FA}';
      case 'fashion':
        return '\u{1F455}';
      case 'property':
        return '\u{1F3E0}';
      case 'agriculture':
        return '\u{1F33E}';
      case 'health & beauty':
        return '\u{1F484}';
      case 'jobs':
        return '\u{1F4BC}';
      default:
        return '\u{1F4E6}';
    }
  }

  String _bestTimeFor(String category) {
    switch (category.toLowerCase()) {
      case 'phones & tablets':
      case 'electronics':
        return '6-8 PM';
      case 'furniture':
      case 'property':
        return '10 AM-2 PM';
      case 'vehicles':
        return 'Weekends';
      default:
        return 'Evenings';
    }
  }

  String _formatPrice(double price) {
    if (price >= 1000000) {
      return 'MWK ${(price / 1000000).toStringAsFixed(1)}M';
    }
    return 'MWK ${price.toStringAsFixed(0)}';
  }
}

final marketInsightsProvider =
    StateNotifierProvider<MarketInsightsNotifier, MarketInsightsState>((ref) {
      final dataSource = ref.watch(supabaseDatabaseDataSourceProvider);
      return MarketInsightsNotifier(dataSource);
    });
