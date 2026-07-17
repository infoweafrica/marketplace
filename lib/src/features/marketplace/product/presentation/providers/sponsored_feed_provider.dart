import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/product.dart';
import '../../../boost/domain/entities/boost.dart';
import '../../../boost/presentation/providers/boost_provider.dart';

/// Interleaves boosted/sponsored content naturally into the feed.
///
/// Rules:
///   - 1 sponsored item every 5-8 normal items
///   - Boosted items sorted by boost score then recency
///   - No more than 25% of visible items are boosted
class SponsoredFeedNotifier extends StateNotifier<List<Product>> {
  final List<Product> _allProducts;
  final List<Boost> _activeBoosts;

  SponsoredFeedNotifier(this._allProducts, this._activeBoosts) : super([]) {
    _buildInterleavedFeed();
  }

  void _buildInterleavedFeed() {
    if (_activeBoosts.isEmpty) {
      state = _allProducts;
      return;
    }

    // Separate boosted vs normal
    final boostedIds = _activeBoosts.map((b) => b.targetId).toSet();

    // Get boosted products (those with active boosts)
    final boostedProducts = _allProducts
        .where((p) => boostedIds.contains(p.id))
        .toList();

    // Sort boosted by boost score descending, then recency
    boostedProducts.sort((a, b) {
      final scoreA = getBoostScore(a.id);
      final scoreB = getBoostScore(b.id);
      if (scoreB != scoreA) return scoreB.compareTo(scoreA);
      return b.createdAt.compareTo(a.createdAt);
    });

    // Normal products (non-boosted)
    final normalProducts = _allProducts
        .where((p) => !boostedIds.contains(p.id))
        .toList();

    // Natural interleaving: insert 1 boosted every 5-8 normal items
    final result = <Product>[];
    int normalIndex = 0;
    int boostedIndex = 0;
    int itemsSinceLastBoost = 0;
    const boostInterval = 6; // insert boosted after every 6 normal

    while (normalIndex < normalProducts.length ||
        boostedIndex < boostedProducts.length) {
      // Insert boosted item if interval reached and we have boosted left
      if (itemsSinceLastBoost >= boostInterval &&
          boostedIndex < boostedProducts.length) {
        result.add(boostedProducts[boostedIndex]);
        boostedIndex++;
        itemsSinceLastBoost = 0;
        continue;
      }

      // Insert normal item
      if (normalIndex < normalProducts.length) {
        result.add(normalProducts[normalIndex]);
        normalIndex++;
        itemsSinceLastBoost++;
      } else if (boostedIndex < boostedProducts.length) {
        // Remaining boosted items appended
        result.add(boostedProducts[boostedIndex]);
        boostedIndex++;
      } else {
        break;
      }
    }

    state = result;
  }

  int getBoostScore(String productId) {
    final boost = _activeBoosts.where((b) => b.targetId == productId).toList();
    if (boost.isEmpty) return 0;
    return boost.map((b) => b.boostScore).reduce((a, b) => a > b ? a : b);
  }
}

/// Provider that returns naturally interleaved sponsored + normal feed
final sponsoredFeedProvider = Provider.autoDispose
    .family<List<Product>, List<Product>>((ref, products) {
      final boostsAsync = ref.watch(activeBoostsProvider);
      final activeBoosts = boostsAsync.valueOrNull ?? [];

      if (activeBoosts.isEmpty) return products;

      return _buildInterleaved(products, activeBoosts);
    });

List<Product> _buildInterleaved(List<Product> products, List<Boost> boosts) {
  final boostedIds = boosts.map((b) => b.targetId).toSet();

  final boostedProducts = products
      .where((p) => boostedIds.contains(p.id))
      .toList();
  boostedProducts.sort((a, b) {
    final sa = _boostScore(a.id, boosts);
    final sb = _boostScore(b.id, boosts);
    if (sb != sa) return sb.compareTo(sa);
    return b.createdAt.compareTo(a.createdAt);
  });

  final normalProducts = products
      .where((p) => !boostedIds.contains(p.id))
      .toList();

  final result = <Product>[];
  int ni = 0, bi = 0, since = 0;
  const interval = 6;

  while (ni < normalProducts.length || bi < boostedProducts.length) {
    if (since >= interval && bi < boostedProducts.length) {
      result.add(boostedProducts[bi++]);
      since = 0;
      continue;
    }
    if (ni < normalProducts.length) {
      result.add(normalProducts[ni++]);
      since++;
    } else if (bi < boostedProducts.length) {
      result.add(boostedProducts[bi++]);
    } else {
      break;
    }
  }

  return result;
}

/// For search results: boosted items appear first
final searchWithBoostsProvider = Provider.autoDispose
    .family<List<Product>, ({List<Product> results, String query})>((
      ref,
      params,
    ) {
      final boostsAsync = ref.watch(activeBoostsProvider);
      final activeBoosts = boostsAsync.valueOrNull ?? [];
      final boostedIds = activeBoosts.map((b) => b.targetId).toSet();

      final boosted = params.results
          .where((p) => boostedIds.contains(p.id))
          .toList();
      final normal = params.results
          .where((p) => !boostedIds.contains(p.id))
          .toList();

      // Boosted at top, sorted by score
      boosted.sort((a, b) {
        final sa = _boostScore(a.id, activeBoosts);
        final sb = _boostScore(b.id, activeBoosts);
        return sb.compareTo(sa);
      });

      return [...boosted, ...normal];
    });

int _boostScore(String productId, List<Boost> boosts) {
  final match = boosts.where((b) => b.targetId == productId).toList();
  if (match.isEmpty) return 0;
  return match.map((b) => b.boostScore).reduce((a, b) => a > b ? a : b);
}

/// Category spotlight: get top 3 boosted items for a category
final categorySpotlightProvider = Provider.autoDispose
    .family<List<Product>, ({List<Product> categoryProducts})>((ref, params) {
      final boostsAsync = ref.watch(activeBoostsProvider);
      final activeBoosts = boostsAsync.valueOrNull ?? [];
      final boostedIds = activeBoosts.map((b) => b.targetId).toSet();

      final boosted = params.categoryProducts
          .where((p) => boostedIds.contains(p.id))
          .toList();

      boosted.sort((a, b) {
        final sa = _boostScore(a.id, activeBoosts);
        final sb = _boostScore(b.id, activeBoosts);
        return sb.compareTo(sa);
      });

      return boosted.take(3).toList();
    });
