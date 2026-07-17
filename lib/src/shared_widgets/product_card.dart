import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/domain/entities/product.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/presentation/providers/product_likes_provider.dart';
import 'package:weafrica_marketplace/src/theme.dart';

/// Marketplace product card — identical to homepage grid product card design.
///
/// Used everywhere across the app for consistent visual identity.
class ProductCard extends ConsumerWidget {
  final Product product;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  final bool showAddToCart;
  final bool showLocation;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onAddToCart,
    this.showAddToCart = false,
    this.showLocation = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageUrl = product.imageUrls.isNotEmpty ? product.imageUrls.first : null;
    final likeNotifier = ref.watch(productLikeNotifierProvider.notifier);
    final isLiked = likeNotifier.isLiked(product.id);
    final user = ref.watch(currentUserProvider);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(WeAfricaTheme.rMd),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(WeAfricaTheme.rMd),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image ──
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          placeholder: (_, __) => Container(color: Colors.grey.shade100),
                          errorWidget: (_, __, ___) => Container(
                            color: const Color(0xFFE8F0E4),
                            child: Icon(
                              _placeholderIcon(),
                              size: 32,
                              color: const Color(0xFFA0B89A),
                            ),
                          ),
                        )
                      : Container(
                          color: const Color(0xFFE8F0E4),
                          child: Icon(
                            _placeholderIcon(),
                            size: 32,
                            color: const Color(0xFFA0B89A),
                          ),
                        ),
                  // ── Heart/Like Button ──
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.3),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: Icon(
                          isLiked ? Icons.favorite : Icons.favorite_border,
                          color: isLiked ? Colors.red : Colors.white,
                          size: 20,
                        ),
                        onPressed: () async {
                          if (user == null) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Please login to like products'),
                                backgroundColor: Colors.orange,
                                duration: Duration(seconds: 2),
                              ),
                            );
                            return;
                          }
                          try {
                            await ref.read(productLikeNotifierProvider.notifier).toggleLike(product.id);
                            ref.invalidate(productLikeCountProvider(product.id));
                            ref.invalidate(productLikedProvider(product.id));
                            ref.invalidate(userLikedProductIdsProvider);
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Please login to like products'),
                                  backgroundColor: Colors.orange,
                                ),
                              );
                            }
                          }
                        },
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 36,
                          minHeight: 36,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // ── Info ──
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    CurrencyFormatter.format(product.price, product.currency),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF444444),
                    ),
                  ),
                  if (showLocation) ...[
                    const SizedBox(height: 2),
                    Text(
                      product.location ?? 'Malawi',
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade500),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _placeholderIcon() {
    final cat = product.categoryName.toLowerCase();
    if (cat.contains('vehicle') || cat.contains('auto')) return Icons.directions_car;
    if (cat.contains('phone') || cat.contains('mobile')) return Icons.phone_iphone;
    if (cat.contains('fashion') || cat.contains('cloth')) return Icons.checkroom;
    if (cat.contains('electronics')) return Icons.devices;
    if (cat.contains('home') || cat.contains('garden') || cat.contains('property')) return Icons.chair;
    return Icons.shopping_bag;
  }
}