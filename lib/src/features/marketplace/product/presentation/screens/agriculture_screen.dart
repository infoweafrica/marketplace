import 'package:weafrica_marketplace/src/shared_widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:weafrica_marketplace/src/shared_widgets/listing_recommendation_bar.dart';
import '../providers/product_provider.dart';

class AgricultureScreen extends ConsumerWidget {
  const AgricultureScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agricultureAsync = ref.watch(
      productsProvider(
        const ProductFilter(
          categoryId: 'agriculture',
          limit: 50,
          sortBy: 'newest',
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Agriculture'),
      ),
      body: agricultureAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading agriculture: $e')),
        data: (agriculture) {
          if (agriculture.isEmpty) {
            return const Center(child: Text('No agriculture available'));
          }
          return Column(
            children: [
              const ListingRecommendationBar(
                categoryLabel: 'Agriculture',
                targetType: 'agriculture',
                seeAllRoute: '/agriculture',
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: agriculture.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.72,
                  ),
                  itemBuilder: (context, index) {
                    final item = agriculture[index];
                    return ProductCard(
                      product: item,
                      onTap: () => context.push('/product/${item.id}'),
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
