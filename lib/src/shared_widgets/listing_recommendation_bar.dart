import 'package:flutter/material.dart';
import '../core/utils/currency_formatter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/marketplace/product/domain/entities/product.dart';
import '../features/marketplace/recommendations/presentation/providers/recommendation_provider.dart';
import '../theme.dart';

/// A compact recommendation bar for category listing screens.
///
/// Shows a "Trending in [category]" horizontal scroll at the top
/// of any listing screen (Vehicles, Property, Jobs, Services, Agriculture).
class ListingRecommendationBar extends ConsumerStatefulWidget {
  const ListingRecommendationBar({
    super.key,
    required this.categoryLabel,
    required this.targetType,
    required this.seeAllRoute,
    this.productCardBuilder,
  });

  final String categoryLabel;
  final String targetType;
  final String seeAllRoute;
  final Widget Function(Product)? productCardBuilder;

  @override
  ConsumerState<ListingRecommendationBar> createState() =>
      _ListingRecommendationBarState();
}

class _ListingRecommendationBarState
    extends ConsumerState<ListingRecommendationBar> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _load());
  }

  @override
  void didUpdateWidget(covariant ListingRecommendationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetType != widget.targetType) {
      _loaded = false;
      Future.microtask(() => _load());
    }
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      await ref.read(recommendationProvider.notifier).loadForYou('anonymous');
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final recState = ref.watch(recommendationProvider);

    final products = recState.recommendedForYou.isNotEmpty
        ? recState.recommendedForYou
        : recState.trendingProducts;

    if (products.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Row(
            children: [
              const Icon(
                Icons.trending_up,
                color: WeAfricaTheme.accent,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Trending in ${widget.categoryLabel}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.push(widget.seeAllRoute),
                child: const Text(
                  'See all',
                  style: TextStyle(color: WeAfricaTheme.accent, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: products.length.clamp(0, 8),
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final product = products[i];
              if (widget.productCardBuilder != null) {
                return SizedBox(
                  width: 130,
                  child: widget.productCardBuilder!(product),
                );
              }
              return SizedBox(
                width: 130,
                child: _MiniProductCard(product: product),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        const Divider(),
      ],
    );
  }
}

class _MiniProductCard extends StatelessWidget {
  const _MiniProductCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/product/${product.id}'),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE2E2E2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 60,
              decoration: const BoxDecoration(
                color: Color(0xFFD7EAD2),
                borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
              ),
              child: const Center(
                child: Icon(Icons.trending_up, color: Colors.white, size: 30),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Text(
                CurrencyFormatter.format(product.price, product.currency),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                product.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
