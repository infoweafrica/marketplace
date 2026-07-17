import 'package:weafrica_marketplace/src/shared_widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:weafrica_marketplace/src/shared_widgets/listing_recommendation_bar.dart';
import '../../../properties/domain/entities/property.dart' as agent;
import '../../../properties/presentation/providers/property_provider.dart';
import '../../../properties/presentation/widgets/property_card.dart';
import '../../domain/entities/product.dart';
import '../providers/product_provider.dart';

class PropertyScreen extends ConsumerWidget {
  const PropertyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(
      productsProvider(
        const ProductFilter(
          categoryId: 'property',
          limit: 50,
          sortBy: 'newest',
        ),
      ),
    );
    // Agent-listed properties (public.properties table) are a separate,
    // richer data source from generic products with categoryId='property' —
    // merged here rather than replacing the generic feed, so existing
    // sellers who listed a house as a plain product don't lose visibility.
    final agentPropertiesAsync = ref.watch(propertiesProvider);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Property'),
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading properties: $e')),
        data: (products) {
          final agentProperties = agentPropertiesAsync.valueOrNull ?? const [];
          if (products.isEmpty && agentProperties.isEmpty) {
            return const Center(child: Text('No properties available'));
          }
          final items = <_PropertyListItem>[
            ...products.map(_PropertyListItem.product),
            ...agentProperties.map(_PropertyListItem.agent),
          ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return Column(
            children: [
              const ListingRecommendationBar(
                categoryLabel: 'Property',
                targetType: 'property',
                seeAllRoute: '/property',
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.72,
                  ),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    if (item.product != null) {
                      final product = item.product!;
                      return ProductCard(
                        product: product,
                        onTap: () => context.push('/product/${product.id}'),
                      );
                    }
                    final property = item.property!;
                    return PropertyCard(
                      property: property,
                      onTap: () => context.push('/property/${property.id}'),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _PropertyListItem {
  final Product? product;
  final agent.Property? property;
  final DateTime createdAt;

  _PropertyListItem._(this.product, this.property, this.createdAt);

  factory _PropertyListItem.product(Product p) => _PropertyListItem._(p, null, p.createdAt);
  factory _PropertyListItem.agent(agent.Property p) => _PropertyListItem._(null, p, p.createdAt);
}
