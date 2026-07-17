import 'package:weafrica_marketplace/src/shared_widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/product_provider.dart';

class B2BScreen extends ConsumerWidget {
  const B2BScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b2bAsync = ref.watch(
      productsProvider(
        const ProductFilter(categoryId: 'b2b', limit: 50, sortBy: 'newest'),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('B2B'),
      ),
      body: b2bAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading b2b: $e')),
        data: (b2b) {
          if (b2b.isEmpty) {
            return const Center(child: Text('No b2b available'));
          }

          return GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: b2b.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              final service = b2b[index];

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
