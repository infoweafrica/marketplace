import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';
import 'package:weafrica_marketplace/src/shared_widgets/product_card.dart';
import 'package:weafrica_marketplace/src/shared_widgets/whatsapp_share_sheet.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/domain/entities/product.dart';
import 'package:weafrica_marketplace/src/features/marketplace/chat/presentation/providers/chat_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/presentation/providers/product_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/presentation/providers/product_likes_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/saved/presentation/providers/saved_items_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/data/repositories/share_events_repository.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/presentation/providers/recently_viewed_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/presentation/providers/whatsapp_boost_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/recommendations/presentation/providers/recommendation_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/cart/presentation/providers/cart_provider.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:dio/dio.dart';

class ProductDetailScreen extends ConsumerWidget {
  final String productId;
  final String? shareRef;
  const ProductDetailScreen({super.key, required this.productId, this.shareRef});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(productDetailProvider(productId));
    final user = ref.watch(currentUserProvider);
    ref.watch(productViewTrackedProvider(productId));
    if (shareRef != null && shareRef!.isNotEmpty) {
      ref.watch(shareClickTrackedProvider(shareRef!));
    }
    return productAsync.when(
      loading: () => _buildLoadingSkeleton(context),
      error: (err, _) => _buildErrorState(context, ref),
      data: (product) {
        if (product == null) return _buildNotFound(context);
        // Record this product ID in recently viewed (non-blocking)
        Future.microtask(() {
          ref.read(recentlyViewedProvider.notifier).recordView(productId);
          if (user != null) {
            ref.read(recommendationServiceProvider).track(
              userId: user.uid,
              activityType: 'view',
              targetType: 'product',
              targetId: productId,
              metadata: {'category_name': product.categoryName},
            );
          }
        });
        return _buildDetail(context, ref, product, user);
      },
    );
  }

  Widget _buildLoadingSkeleton(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(title: const Text('Loading...')),
      body: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(height: 300, color: Colors.grey.shade200),
          Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _shimmerBox(180, 24), const SizedBox(height: 8),
            _shimmerBox(260, 20), const SizedBox(height: 12),
            _shimmerBox(200, 16), const SizedBox(height: 20),
            const Divider(), const SizedBox(height: 12),
            _shimmerBox(280, 80), const SizedBox(height: 20),
            _shimmerBox(double.infinity, 120),
          ])),
        ]),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop())),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.error_outline, size: 64, color: Colors.grey),
        const SizedBox(height: 16),
        const Text('Failed to load product', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 24),
        ElevatedButton(onPressed: () => ref.invalidate(productDetailProvider(productId)), child: const Text('Retry')),
      ]))),
    );
  }

  Widget _buildNotFound(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: BackButton(onPressed: () => context.pop())),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        const Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey),
        const SizedBox(height: 16),
        const Text('Product not found', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text('This listing may have been removed or sold.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 24),
        ElevatedButton(onPressed: () => context.go('/'), child: const Text('Go Home')),
      ]))),
    );
  }

  Widget _buildDetail(BuildContext context, WidgetRef ref, Product product, dynamic user) {
    final images = product.imageUrls.isNotEmpty ? product.imageUrls : <String>[];
    final likeNotifier = ref.watch(productLikeNotifierProvider.notifier);
    final isLiked = likeNotifier.isLiked(product.id);
    final likeCountAsync = ref.watch(productLikeCountProvider(product.id));
    final likeCount = likeCountAsync.valueOrNull ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      body: Column(children: [
        // ════════════════════════════════════════════
        Expanded(
          child: CustomScrollView(slivers: [
            // ─── SECTION 1: Product Image Gallery ───
            _buildImageGallery(context, ref, images, product, isLiked),

            // ─── SECTION 2: Basic Info ───
            _buildBasicInfo(product),

            // ─── Like Count Display ───
            _buildLikeCountBar(context, ref, product, isLiked, likeCount),

            // ─── SECTION 3: Seller Card ───
            _buildSellerSection(context, product),

            // ─── SECTION 4: Trust & Safety ───
            _buildTrustSafety(product),

            // ─── SECTION 5: Description & Specs ───
            _buildDescriptionSpecs(product),

            // ─── SECTION 7: Delivery ───
            _buildDeliverySection(product),

            // ─── SECTION 9: Related Products ───
            _buildRelatedProducts(context, ref, product),

            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ]),
        ),

        // ─── SECTION 6: Buyer Actions Bottom Bar ───
        _buildBottomBar(context, ref, product, user),
      ]),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SECTION 1: Image Gallery
  // ═══════════════════════════════════════════════════════════════
  Widget _buildImageGallery(BuildContext context, WidgetRef ref, List<String> images, Product product, bool isLiked) {
    final pageCtrl = PageController();
    int currentPage = 0;

    return SliverAppBar(
      expandedHeight: 340,
      pinned: true,
      leading: Container(
        margin: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), shape: BoxShape.circle),
        child: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20), onPressed: () => context.pop()),
      ),
      actions: [
        Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), shape: BoxShape.circle),
          child: IconButton(
            icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border, color: isLiked ? Colors.red : Colors.white, size: 20),
            onPressed: () async {
              final user = ref.read(currentUserProvider);
              if (user == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please login to like products'), backgroundColor: Colors.orange),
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
                    const SnackBar(content: Text('Please login to like products'), backgroundColor: Colors.orange),
                  );
                }
              }
            },
          ),
        ),
        Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.4), shape: BoxShape.circle),
          child: IconButton(icon: const Icon(Icons.share, color: Colors.white, size: 20), onPressed: () => _shareProduct(context, ref, product)),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Stack(fit: StackFit.expand, children: [
          if (images.isEmpty)
            Container(color: const Color(0xFFE8F0E4), child: const Icon(Icons.image_outlined, size: 80, color: Color(0xFFA0B89A)))
          else
            GestureDetector(
              onTap: () => _showImageZoom(context, images, 0),
              child: PageView.builder(
                controller: pageCtrl,
                itemCount: images.length,
                itemBuilder: (_, i) => CachedNetworkImage(
                  imageUrl: images[i], fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: Colors.grey.shade200),
                  errorWidget: (_, __, ___) => Container(color: const Color(0xFFE8F0E4), child: const Icon(Icons.image, size: 64, color: Color(0xFFA0B89A))),
                ),
              ),
            ),
          // Badges
          if (product.isUrgent)
            Positioned(left: 16, top: kToolbarHeight + 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFEF4444), Color(0xFFDC2626)]), borderRadius: BorderRadius.circular(8)), child: const Text('URGENT', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)))),
          if (product.isSponsored)
            Positioned(right: 16, top: kToolbarHeight + 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), decoration: BoxDecoration(gradient: WeAfricaTheme.goldGradient, borderRadius: BorderRadius.circular(8)), child: const Text('FEATURED', style: TextStyle(color: Color(0xFF0F172A), fontSize: 11, fontWeight: FontWeight.w800)))),
          if (images.length > 1)
            Positioned(bottom: 12, left: 0, right: 0, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(images.length, (i) => Container(width: 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(shape: BoxShape.circle, color: i == 0 ? Colors.white : Colors.white.withValues(alpha: 0.4)))))),

          // Image count badge
          if (images.length > 1)
            Positioned(bottom: 12, right: 12, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(10)), child: Text('1/${images.length}', style: const TextStyle(color: Colors.white, fontSize: 11)))),
        ]),
      ),
    );
  }

  void _showImageZoom(BuildContext context, List<String> images, int initial) {
    final ctrl = PageController(initialPage: initial);
    showDialog(
      context: context,
      builder: (_) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0, leading: IconButton(icon: const Icon(Icons.close, color: Colors.white), onPressed: () => Navigator.pop(context))),
        body: PageView.builder(
          controller: ctrl,
          itemCount: images.length,
          itemBuilder: (_, i) => InteractiveViewer(child: Center(child: CachedNetworkImage(imageUrl: images[i], fit: BoxFit.contain, placeholder: (_, __) => const Center(child: CircularProgressIndicator(color: Colors.white))))),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SECTION 2: Basic Info
  // ═══════════════════════════════════════════════════════════════
  Widget _buildBasicInfo(Product product) {
    return SliverToBoxAdapter(
      child: Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8)]),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Price row
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Flexible(child: Text(CurrencyFormatter.format(product.price, product.currency), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF0F172A)))),
            const SizedBox(width: 8),
            const Spacer(),
            if (product.areaPriceLowest != null && product.price <= product.areaPriceLowest!)
              Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFF22C55E).withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)), child: const Text('Lowest in area', style: TextStyle(fontSize: 10, color: Color(0xFF16A34A), fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 8),

          // Title
          Text(product.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A), height: 1.3)),
          const SizedBox(height: 12),

          // Info chips
          Wrap(spacing: 8, runSpacing: 8, children: [
            _chip(Icons.location_on_outlined, product.location ?? 'Malawi'),
            _chip(Icons.category_outlined, product.categoryName),
            _chip(Icons.circle, product.moderationStatus == 'approved' ? 'Available' : 'Pending'),
            _chip(Icons.access_time, _timeAgo(product.createdAt)),
            _chipChildren(Icons.visibility_outlined, Text('${product.viewCount} views', style: const TextStyle(fontSize: 12, color: Color(0xFF555555)))),
          ]),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Like Count Bar
  // ═══════════════════════════════════════════════════════════════
  Widget _buildLikeCountBar(BuildContext context, WidgetRef ref, Product product, bool isLiked, int likeCount) {
    final isSaved = ref.watch(isProductSavedProvider(product.id)).valueOrNull ?? false;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8)],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              GestureDetector(
                onTap: () async {
                  final user = ref.read(currentUserProvider);
                  if (user == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please login to save products'), backgroundColor: Colors.orange),
                    );
                    return;
                  }
                  final repo = ref.read(savedItemsRepositoryProvider);
                  if (isSaved) {
                    await repo.removeSavedItem(user.uid, product.id);
                  } else {
                    await repo.saveItem(user.uid, {
                      'product_id': product.id,
                      'product_title': product.name,
                      'seller_name': product.sellerName,
                      'product_price': product.price,
                      'product_currency': product.currency,
                      'product_image': product.imageUrls.isNotEmpty ? product.imageUrls.first : null,
                    });
                  }
                  ref.invalidate(isProductSavedProvider(product.id));
                  ref.invalidate(savedItemsProvider(user.uid));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isSaved ? 'Removed from saved' : 'Saved!'),
                        backgroundColor: isSaved ? Colors.grey : Colors.green,
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  }
                },
                child: Row(
                  children: [
                    Icon(
                      isSaved ? Icons.bookmark : Icons.bookmark_border,
                      color: isSaved ? WeAfricaTheme.accent : Colors.grey.shade600,
                      size: 28,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Save',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isSaved ? WeAfricaTheme.accent : Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () async {
                  final user = ref.read(currentUserProvider);
                  if (user == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Please login to like products'), backgroundColor: Colors.orange),
                    );
                    return;
                  }
                  try {
                    final liked = await ref.read(productLikeNotifierProvider.notifier).toggleLike(product.id);
                    ref.invalidate(productLikeCountProvider(product.id));
                    ref.invalidate(productLikedProvider(product.id));
                    ref.invalidate(userLikedProductIdsProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(liked ? 'Liked!' : 'Removed from likes'),
                          backgroundColor: liked ? Colors.green : Colors.grey,
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please login to like products'), backgroundColor: Colors.orange),
                      );
                    }
                  }
                },
                child: Row(
                  children: [
                    Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border,
                      color: isLiked ? Colors.red : Colors.grey.shade600,
                      size: 28,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$likeCount ${likeCount == 1 ? 'like' : 'likes'}',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: isLiked ? Colors.red : Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SECTION 3: Seller Card
  // ═══════════════════════════════════════════════════════════════
  Widget _buildSellerSection(BuildContext context, Product product) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Seller', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
          const SizedBox(height: 10),
          InkWell(
            onTap: () => context.push('/business/${product.sellerId}'),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E5E5))),
              child: Row(children: [
                // Avatar
                CircleAvatar(radius: 28, backgroundColor: WeAfricaTheme.accent.withValues(alpha: 0.15), child: Text(product.sellerName.isNotEmpty ? product.sellerName[0].toUpperCase() : 'S', style: const TextStyle(color: WeAfricaTheme.accent, fontWeight: FontWeight.w800, fontSize: 20))),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text(product.sellerName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16))),
                    const SizedBox(width: 6),
                    if (product.sellerIsVerified) const Icon(Icons.verified, color: Color(0xFF22C55E), size: 18),
                    if (product.sellerPremiumTrusted) ...[
                      const SizedBox(width: 4),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: WeAfricaTheme.accent.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4)), child: const Text('Premium', style: TextStyle(fontSize: 10, color: WeAfricaTheme.accent, fontWeight: FontWeight.w700))),
                    ],
                  ]),
                  const SizedBox(height: 4),
                  Row(children: [
                    _trustStars(product.sellerTrustScore),
                    const SizedBox(width: 8),
                    Text('Trust ${product.sellerTrustScore}%', style: const TextStyle(fontSize: 12, color: Color(0xFF555555), fontWeight: FontWeight.w500)),
                  ]),
                  const SizedBox(height: 2),
                  Text('${product.reviewCount ?? 0} reviews · ${product.viewCount} products listed', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ])),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(border: Border.all(color: WeAfricaTheme.accent), borderRadius: BorderRadius.circular(8)),
                  child: const Text('View Store', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: WeAfricaTheme.accent)),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SECTION 4: Trust & Safety
  // ═══════════════════════════════════════════════════════════════
  Widget _buildTrustSafety(Product product) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Trust & Safety', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E5E5))),
            child: Column(children: [
              _trustRow(Icons.shield_outlined, Colors.green, _deliveryRiskLabel(product.deliveryRiskLevel), 'Delivery risk level'),
              const Divider(height: 16),
              _trustRow(Icons.payment_outlined, const Color(0xFF3B82F6), 'Safe Payment', 'Payments are protected via trusted providers'),
              const Divider(height: 16),
              _trustRow(Icons.verified_user_outlined, WeAfricaTheme.accent, 'Buyer Protection', 'Get your money back if item is not as described'),
              const Divider(height: 16),
              _trustRow(Icons.flag_outlined, Colors.red, 'Report Listing', 'Tap to report suspicious or inappropriate listing'),
            ]),
          ),
        ]),
      ),
    );
  }

  String _deliveryRiskLabel(String level) {
    switch (level) {
      case 'high': return 'Delivery: High Risk';
      case 'medium': return 'Delivery: Medium Risk';
      default: return 'Delivery: Low Risk';
    }
  }

  Widget _trustRow(IconData icon, Color color, String title, String subtitle) {
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(8),
      child: Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color, size: 18)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        ])),
        const Icon(Icons.chevron_right, size: 16, color: Colors.grey),
      ])),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SECTION 5: Description & Specs
  // ═══════════════════════════════════════════════════════════════
  Widget _buildDescriptionSpecs(Product product) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Description', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E5E5))),
            child: Text(product.description.isNotEmpty ? product.description : 'No description provided.', style: const TextStyle(fontSize: 14, height: 1.5, color: Color(0xFF444444))),
          ),
          const SizedBox(height: 12),

          // Specs table
          Text('Specifications', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E5E5))),
            child: Column(children: [
              _specRow('Category', product.categoryName),
              _specRow('Location', product.location ?? 'Malawi'),
              _specRow('Currency', product.currency),
              _specRow('Stock', product.stockQuantity > 0 ? '${product.stockQuantity} available' : 'Out of stock'),
              _specRow('Condition', product.isAvailable ? 'Available' : 'Not available'),
              _specRow('Delivery', product.deliveryAvailable ? 'Available' : 'Pickup only'),
              _specRow('Pickup today', product.pickupAvailableToday ? 'Yes' : 'No'),
              _specRow('Posted', _timeAgo(product.createdAt)),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _specRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF333333)),
          ),
        ),
      ]),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SECTION 7: Delivery
  // ═══════════════════════════════════════════════════════════════
  Widget _buildDeliverySection(Product product) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Delivery', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFE5E5E5))),
            child: Column(children: [
              _delRow(Icons.local_shipping, product.deliveryAvailable ? 'Delivery available' : 'Pickup only', product.deliveryAvailable ? 'Estimated delivery within 2-4 days' : 'Buyer must pick up from seller'),
              const Divider(height: 16),
              _delRow(Icons.location_city, product.location ?? 'Malawi', product.area ?? 'Nearby area'),
              const Divider(height: 16),
              _delRow(Icons.attach_money, product.deliveryAvailable ? 'MWK 3,000 - 8,000' : 'Free pickup', 'Estimated delivery cost based on distance'),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _delRow(IconData icon, String title, String subtitle) {
    return Row(children: [
      Icon(icon, size: 20, color: WeAfricaTheme.accent),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ])),
    ]);
  }

  // ═══════════════════════════════════════════════════════════════
  // SECTION 9: Related Products
  // ═══════════════════════════════════════════════════════════════
  Widget _buildRelatedProducts(BuildContext context, WidgetRef ref, Product product) {
    final relatedAsync = ref.watch(productsProvider(ProductFilter(categoryId: product.categoryId, limit: 10, sortBy: 'newest')));
    return relatedAsync.when(
      loading: () => const SliverToBoxAdapter(child: SizedBox(height: 100, child: Center(child: CircularProgressIndicator(strokeWidth: 2)))),
      error: (_, __) => const SliverToBoxAdapter(child: SizedBox.shrink()),
      data: (products) {
        if (products.length <= 1) return const SliverToBoxAdapter(child: SizedBox.shrink());
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Related Products', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A))),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length - 1,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.72, crossAxisSpacing: 12, mainAxisSpacing: 12),
                itemBuilder: (_, i) {
                  final related = products[i + 1]; // skip current
                  return ProductCard(
                    product: related,
                    onTap: () => context.push('/product/${related.id}'),
                  );
                },
              ),
            ]),
          ),
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // SECTION 6: Buyer Actions Bottom Bar
  // ═══════════════════════════════════════════════════════════════
  Widget _buildBottomBar(BuildContext context, WidgetRef ref, Product product, dynamic user) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 24),
      decoration: BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -2))]),
      child: SafeArea(
        child: Row(children: [
          // Chat Seller
          SizedBox(
            width: 46, height: 46,
            child: OutlinedButton(
              onPressed: () => _openChat(context, ref, product),
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Icon(Icons.chat_bubble_outline, size: 20, color: WeAfricaTheme.accent),
            ),
          ),
          const SizedBox(width: 6),
          // Call Seller
          SizedBox(
            width: 46, height: 46,
            child: OutlinedButton(
              onPressed: () => _callSeller(context, product),
              style: OutlinedButton.styleFrom(padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              child: const Icon(Icons.call_outlined, size: 20, color: Color(0xFF22C55E)),
            ),
          ),
          const SizedBox(width: 6),
          // Add to Cart
          Expanded(
            child: SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () {
                  ref.read(cartProvider(user?.uid ?? '').notifier).addToCart(product);
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${product.name} added to cart'), backgroundColor: Colors.green, duration: const Duration(seconds: 2)));
                },
                icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                label: const Text('Add to Cart', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent.withValues(alpha: 0.15), foregroundColor: WeAfricaTheme.accentDark, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: WeAfricaTheme.accent.withValues(alpha: 0.3)))),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // Buy Now
          Expanded(
            child: SizedBox(
              height: 46,
              child: ElevatedButton.icon(
                onPressed: () => context.push('/checkout'),
                icon: const Icon(Icons.bolt, size: 18),
                label: const Text('Buy Now', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A), elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // Helpers
  // ═══════════════════════════════════════════════════════════════

  void _shareProduct(BuildContext context, WidgetRef ref, Product product) {
    final card = ref.read(whatsappBoostProvider.notifier).buildShareCard(
          productId: product.id,
          productName: product.name,
          price: product.price,
          currency: product.currency,
          location: product.location ?? '',
          imageUrl: product.imageUrls.isNotEmpty ? product.imageUrls.first : null,
          sellerName: product.sellerName,
          trustScore: product.sellerTrustScore,
        );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WhatsAppShareSheet(shareCard: card),
    );
  }

  Future<void> _callSeller(BuildContext context, Product product) async {
    try {
      final row = await SupabaseDatabaseDataSource(dio: Dio()).fetchOne('users', product.sellerId, columns: ['phone_number']);
      final phone = row?['phone_number'] as String?;
      if (phone == null || phone.isEmpty) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Seller has no phone number on file.')),
          );
        }
        return;
      }
      final uri = Uri(scheme: 'tel', path: phone);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the phone dialer.')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not call seller: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  void _openChat(BuildContext context, WidgetRef ref, Product product) async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please sign in to chat')));
      return;
    }
    try {
      final conv = await ref.read(chatRepositoryProvider).getOrCreateConversation(
        buyerId: user.uid,
        sellerId: product.sellerId,
        productId: product.id,
        productTitle: product.name,
        productImage: product.imageUrls.isNotEmpty ? product.imageUrls.first : '',
        productPrice: product.price,
        productCurrency: product.currency,
      );
      if (conv != null && context.mounted) {
        context.push('/chat/${conv.id}');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to open chat: $e'), backgroundColor: Colors.red));
      }
    }
  }

  Widget _chip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE5E5E5))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF555555))),
      ]),
    );
  }

  Widget _chipChildren(IconData icon, Widget child) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE5E5E5))),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: Colors.grey.shade600),
        const SizedBox(width: 4),
        child,
      ]),
    );
  }

  Widget _trustStars(int score) {
    final starCount = (score / 20).round().clamp(0, 5);
    return Row(mainAxisSize: MainAxisSize.min, children: List.generate(5, (i) {
      if (i < starCount) return const Icon(Icons.star, size: 14, color: Color(0xFFF59E0B));
      return const Icon(Icons.star_border, size: 14, color: Color(0xFFDDDDDD));
    }));
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inDays > 30) return '${diff.inDays ~/ 30}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'just now';
  }

  Widget _shimmerBox(double width, double height) {
    return Container(width: width, height: height, decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(8)));
  }
}