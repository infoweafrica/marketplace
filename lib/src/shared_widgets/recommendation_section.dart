import 'package:flutter/material.dart';
import '../core/utils/currency_formatter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/marketplace/product/domain/entities/product.dart';
import '../features/marketplace/recommendations/domain/entities/interest_profile.dart';
import '../features/marketplace/recommendations/presentation/providers/recommendation_provider.dart';
import '../theme.dart';

/// Reusable recommendation section widget for all detail screens.
///
/// Usage on any detail page:
/// ```dart
/// RecommendationSection(
///   targetId: product.id,
///   targetType: 'product',
///   section: RecommendationSection.listingDetail,
///   label: 'You might also like',
///   productCardBuilder: (product) => _yourProductCard(product),
/// ),
/// ```
class RecommendationSectionWidget extends ConsumerStatefulWidget {
  const RecommendationSectionWidget({
    super.key,
    required this.targetId,
    required this.targetType,
    required this.section,
    this.label,
    this.seeAllRoute,
    this.productCardBuilder,
  });

  final String targetId;
  final String targetType;
  final RecommendationSection section;
  final String? label;
  final String? seeAllRoute;
  final Widget Function(Product)? productCardBuilder;

  @override
  ConsumerState<RecommendationSectionWidget> createState() =>
      _RecommendationSectionState();
}

class _RecommendationSectionState
    extends ConsumerState<RecommendationSectionWidget> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _load());
  }

  @override
  void didUpdateWidget(covariant RecommendationSectionWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetId != widget.targetId) {
      _loaded = false;
      Future.microtask(() => _load());
    }
  }

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;

    final notifier = ref.read(recommendationProvider.notifier);
    await notifier.loadSimilar(widget.targetId, widget.targetType);
    // Also load cross-category recs
    await notifier.loadCrossCategory('anonymous', widget.targetType);
  }

  @override
  Widget build(BuildContext context) {
    final recState = ref.watch(recommendationProvider);

    final similarItems = recState.similarItems;
    final crossCategory = recState.crossCategoryRecs;

    if (recState.isLoading || (similarItems.isEmpty && crossCategory.isEmpty)) {
      return const SizedBox.shrink();
    }

    final label = widget.label ?? 'You might also like';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Similar items section
        if (similarItems.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Row(
              children: [
                const Icon(
                  Icons.thumb_up_alt_outlined,
                  color: WeAfricaTheme.accent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                if (widget.seeAllRoute != null)
                  TextButton(
                    onPressed: () => context.push(widget.seeAllRoute!),
                    child: const Text(
                      'See all',
                      style: TextStyle(color: WeAfricaTheme.accent),
                    ),
                  ),
              ],
            ),
          ),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: similarItems.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final product = similarItems[i];
                if (widget.productCardBuilder != null) {
                  return SizedBox(
                    width: 150,
                    child: widget.productCardBuilder!(product),
                  );
                }
                return _DefaultProductCard(product: product);
              },
            ),
          ),
        ],
        // Cross-category recommendations
        ...crossCategory.entries.map((entry) {
          final catName = entry.key
              .replaceAll('_', ' ')
              .split(' ')
              .map(
                (w) => w.isNotEmpty
                    ? '${w[0].toUpperCase()}${w.substring(1)}'
                    : '',
              )
              .join(' ');
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.auto_awesome,
                      color: WeAfricaTheme.accent,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Also popular — $catName',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 180,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: entry.value.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final product = entry.value[i];
                    if (widget.productCardBuilder != null) {
                      return SizedBox(
                        width: 150,
                        child: widget.productCardBuilder!(product),
                      );
                    }
                    return SizedBox(
                      width: 150,
                      child: _DefaultProductCard(product: product),
                    );
                  },
                ),
              ),
            ],
          );
        }),
        const SizedBox(height: 16),
      ],
    );
  }
}

/// Default product card used when no custom builder is provided
class _DefaultProductCard extends StatelessWidget {
  const _DefaultProductCard({required this.product});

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
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 56,
              color: const Color(0xFFD7EAD2),
              child: Center(
                child: Icon(
                  product.categoryName.toLowerCase().contains('vehicle')
                      ? Icons.directions_car
                      : Icons.shopping_bag,
                  size: 36,
                  color: Colors.white,
                ),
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
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
              child: Row(
                children: [
                  const Icon(Icons.location_on_outlined, size: 10),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Text(
                      product.location ?? 'Nearby',
                      style: const TextStyle(fontSize: 9, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
