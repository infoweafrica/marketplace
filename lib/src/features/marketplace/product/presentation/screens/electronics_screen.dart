import 'package:weafrica_marketplace/src/shared_widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/product_provider.dart';

class ElectronicsScreen extends ConsumerWidget {
  const ElectronicsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final electronicsAsync = ref.watch(
      productsProvider(
        const ProductFilter(
          categoryId: 'electronics',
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
        title: const Text('Electronics'),
      ),
      body: electronicsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading electronics: $e')),
        data: (electronics) {
          if (electronics.isEmpty) {
            return const Center(child: Text('No electronics available'));
          }

          return GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: electronics.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              final service = electronics[index];

              return ProductCard(
                product: service,
                onTap: () => context.push('/product/${service.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
