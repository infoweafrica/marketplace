import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../providers/saved_items_provider.dart';

class SavedItemsScreen extends ConsumerWidget {
  const SavedItemsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/');
            }
          }),
          title: const Text('Saved & Favorites'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.favorite, size: 18), text: 'Likes'),
              Tab(icon: Icon(Icons.bookmark, size: 18), text: 'Saved'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // ── Likes tab (from product_likes table) ──
            _LikedProductsTab(userId: user?.uid ?? ''),
            // ── Saved tab (from saved_items table) ──
            _SavedItemsTab(userId: user?.uid ?? ''),
          ],
        ),
      ),
    );
  }
}

/// Tab: Liked products (product_likes table)
class _LikedProductsTab extends ConsumerWidget {
  final String userId;
  const _LikedProductsTab({required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final likedProductsAsync = ref.watch(likedProductsProvider);

    return likedProductsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Failed to load liked products: $err', textAlign: TextAlign.center),
        ),
      ),
      data: (products) {
        if (products.isEmpty) {
          return const _EmptySavedItems(
            icon: Icons.favorite_border,
            title: 'No liked products yet',
            subtitle: 'Products you like will appear here.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(likedProductsProvider);
            ref.invalidate(likedProductIdsProvider);
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: products.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, index) => _SavedItemTile(item: products[index], isLikedItem: true),
          ),
        );
      },
    );
  }
}

/// Tab: Saved items (saved_items table)
class _SavedItemsTab extends ConsumerWidget {
  final String userId;
  const _SavedItemsTab({required this.userId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savedAsync = ref.watch(savedItemsProvider(userId));

    return savedAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Failed to load saved items: $err', textAlign: TextAlign.center),
        ),
      ),
      data: (items) {
        if (items.isEmpty) {
          return const _EmptySavedItems(
            icon: Icons.bookmark_border,
            title: 'No saved items yet',
            subtitle: 'Products you save will appear here.',
          );
        }

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(savedItemsProvider(userId));
          },
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, index) => _SavedItemTile(item: items[index]),
          ),
        );
      },
    );
  }
}

class _SavedItemTile extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool isLikedItem;

  const _SavedItemTile({
    required this.item,
    this.isLikedItem = false,
  });

  @override
  Widget build(BuildContext context) {
    final name = item['product_title']?.toString() ??
        item['product_name']?.toString() ??
        item['name']?.toString() ??
        'Product';
    final seller = item['seller_name']?.toString() ??
        item['sellerName']?.toString() ??
        'Seller';
    final price = item['product_price']?.toString() ??
        item['price']?.toString() ??
        '0';
    final currency = item['product_currency']?.toString() ??
        item['currency']?.toString() ??
        'MWK';
    String? image;
    final rawImage = item['product_image']?.toString();
    if (rawImage != null && rawImage.isNotEmpty) {
      image = rawImage;
    } else {
      final imageUrls = item['imageUrls'];
      if (imageUrls is List && imageUrls.isNotEmpty) {
        image = imageUrls.first?.toString();
      }
    }
    final productId = item['product_id']?.toString() ??
        item['id']?.toString() ??
        '';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: InkWell(
        onTap: productId.isNotEmpty ? () => context.push('/product/$productId') : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: image != null && image.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: image,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(
                          width: 56,
                          height: 56,
                          color: Colors.grey.shade200,
                          child: const Icon(Icons.image, size: 24, color: Colors.grey),
                        ),
                        errorWidget: (_, __, ___) => Container(
                          width: 56,
                          height: 56,
                          color: const Color(0xFFE8F0E4),
                          child: Icon(
                            isLikedItem ? Icons.favorite : Icons.bookmark,
                            size: 24,
                            color: const Color(0xFFA0B89A),
                          ),
                        ),
                      )
                    : Container(
                        width: 56,
                        height: 56,
                        color: const Color(0xFFE8F0E4),
                        child: Icon(
                          isLikedItem ? Icons.favorite : Icons.bookmark,
                          size: 24,
                          color: const Color(0xFFA0B89A),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$seller · ${CurrencyFormatter.format(double.tryParse(price) ?? 0, currency)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySavedItems extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptySavedItems({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 72,
              color: WeAfricaTheme.accent,
            ),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}