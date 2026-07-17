import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../product/domain/entities/product.dart';
import '../../../product/presentation/providers/product_provider.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';

class SellerDashboardScreen extends ConsumerWidget {
  const SellerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final theme = Theme.of(context);

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please sign in first.')));
    }

    final listingsAsync = ref.watch(sellerProductsProvider(user.uid));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        title: const Text('My Ads'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Add Product',
            onPressed: () => context.push('/seller/add-product'),
          ),
          IconButton(
            icon: const Icon(Icons.flash_on),
            tooltip: 'Quick Sell',
            onPressed: () => context.go('/seller/quick-sell'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(sellerProductsProvider(user.uid)),
        child: listingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              const SizedBox(height: 80),
              Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
              const SizedBox(height: 12),
              Center(child: Text('Could not load your ads: $e', textAlign: TextAlign.center)),
              const SizedBox(height: 12),
              Center(
                child: OutlinedButton(
                  onPressed: () => ref.invalidate(sellerProductsProvider(user.uid)),
                  child: const Text('Retry'),
                ),
              ),
            ],
          ),
          data: (products) {
            if (products.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 100),
                  Icon(Icons.storefront_outlined, size: 64, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      'No ads yet, ${user.displayName ?? 'Seller'}!',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      'Post your first product to start selling',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.add),
                      label: const Text('Add Your First Product'),
                      onPressed: () => context.push('/seller/add-product'),
                    ),
                  ),
                ],
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: products.length,
              itemBuilder: (context, i) => _ProductTile(product: products[i], sellerId: user.uid),
            );
          },
        ),
      ),
    );
  }
}

class _ProductTile extends ConsumerWidget {
  final Product product;
  final String sellerId;
  const _ProductTile({required this.product, required this.sellerId});

  (String, Color) _statusInfo() {
    if (product.moderationStatus == 'pending') return ('Pending Review', Colors.orange);
    if (product.moderationStatus == 'rejected') return ('Rejected', Colors.red);
    if (product.isExpired) return ('Expired', Colors.grey);
    if (!product.isAvailable) return ('Sold', Colors.grey);
    if (product.stockQuantity <= 0) return ('Out of Stock', Colors.grey);
    return ('Live', Colors.green);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this ad?'),
        content: Text('"${product.name}" will be removed permanently.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(productRepositoryProvider).deleteProduct(product.id);
    ref.invalidate(sellerProductsProvider(sellerId));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ad deleted.'), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Future<void> _toggleAvailability(BuildContext context, WidgetRef ref) async {
    await ref.read(productRepositoryProvider).updateProduct(
          id: product.id,
          isAvailable: !product.isAvailable,
        );
    ref.invalidate(sellerProductsProvider(sellerId));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(product.isAvailable ? 'Marked as sold.' : 'Marked as available again.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _renewListing(BuildContext context, WidgetRef ref) async {
    await ref.read(productRepositoryProvider).updateProduct(
          id: product.id,
          expiresAt: DateTime.now().add(const Duration(days: 30)),
          autoRenewed: true,
        );
    ref.invalidate(sellerProductsProvider(sellerId));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Listing renewed for 30 days.'), behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final (statusLabel, statusColor) = _statusInfo();

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: product.imageUrls.isNotEmpty
                  ? Image.network(
                      product.imageUrls.first,
                      width: 72,
                      height: 72,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        width: 72,
                        height: 72,
                        color: Colors.grey[300],
                        child: const Icon(Icons.image),
                      ),
                    )
                  : Container(
                      width: 72,
                      height: 72,
                      color: Colors.grey[300],
                      child: const Icon(Icons.image),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyFormatter.format(product.price, product.currency),
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.visibility_outlined, size: 13, color: theme.colorScheme.onSurfaceVariant),
                          const SizedBox(width: 2),
                          Text(
                            '${product.viewCount}',
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (product.isExpired)
                  IconButton(
                    icon: const Icon(Icons.refresh, size: 20, color: Colors.blue),
                    tooltip: 'Renew listing',
                    onPressed: () => _renewListing(context, ref),
                  ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  tooltip: 'Edit',
                  onPressed: () => context.push('/seller/add-product', extra: product),
                ),
                IconButton(
                  icon: Icon(
                    product.isAvailable ? Icons.check_circle_outline : Icons.replay,
                    size: 20,
                  ),
                  tooltip: product.isAvailable ? 'Mark as sold' : 'Mark as available',
                  onPressed: () => _toggleAvailability(context, ref),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20),
                  tooltip: 'Delete',
                  onPressed: () => _confirmDelete(context, ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
