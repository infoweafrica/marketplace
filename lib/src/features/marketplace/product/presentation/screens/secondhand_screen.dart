import 'package:weafrica_marketplace/src/shared_widgets/product_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/product_provider.dart';

class SecondhandScreen extends ConsumerWidget {
  const SecondhandScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final secondhandAsync = ref.watch(
      productsProvider(
        const ProductFilter(condition: 'Used', limit: 50, sortBy: 'newest'),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Secondhand'),
      ),
      body: secondhandAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error loading secondhand items: $e')),
        data: (secondhand) {
          if (secondhand.isEmpty) {
            return const Center(child: Text('No secondhand items available'));
          }

          return GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: secondhand.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              final item = secondhand[index];

              return ProductCard(
                product: item,
                onTap: () => context.push('/product/${item.id}'),
              );
            },
          );
        },
      ),
    );
  }
}
