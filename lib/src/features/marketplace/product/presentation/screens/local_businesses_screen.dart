import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/products_by_category_provider.dart';
import '../../../../../shared_widgets/product_card.dart';

class LocalBusinessesScreen extends ConsumerWidget {
  const LocalBusinessesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final businessesAsync = ref.watch(
      productsByCategoryProvider('local-businesses'),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Local Businesses'),
      ),
      body: businessesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading local businesses: $e')),
        data: (businesses) {
          if (businesses.isEmpty) {
            return const Center(child: Text('No local businesses available'));
          }

          return GridView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: businesses.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.72,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final business = businesses[index];
              return ProductCard(
                product: business,
                onTap: () => context.push('/product/${business.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
