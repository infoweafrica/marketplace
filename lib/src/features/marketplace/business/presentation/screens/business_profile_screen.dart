import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/shared_widgets/product_card.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../providers/business_provider.dart';

class BusinessProfileScreen extends ConsumerWidget {
  final String sellerId;
  const BusinessProfileScreen({super.key, required this.sellerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(businessProfileProvider(sellerId));
    final currentUid = ref.watch(currentUserProvider)?.uid;
    final isOwnProfile = currentUid == sellerId;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (profile) {
          if (profile == null) {
            return const Center(child: Text('This seller could not be found.'));
          }
          return CustomScrollView(slivers: [
            SliverAppBar(
              expandedHeight: 160,
              pinned: true,
              backgroundColor: WeAfricaTheme.accent,
              actions: [
                if (isOwnProfile)
                  IconButton(icon: const Icon(Icons.edit, color: Colors.white), onPressed: () => context.push('/business/edit')),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: profile.bannerUrl != null
                    ? Image.network(profile.bannerUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: WeAfricaTheme.accent))
                    : Container(color: WeAfricaTheme.accent),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(profile.businessName.isEmpty ? 'Unnamed Business' : profile.businessName,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    ),
                    if (profile.businessVerified)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(color: Colors.blue.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(20)),
                        child: const Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.verified, size: 14, color: Colors.blue),
                          SizedBox(width: 4),
                          Text('Verified', style: TextStyle(color: Colors.blue, fontSize: 11, fontWeight: FontWeight.w700)),
                        ]),
                      ),
                  ]),
                  if (profile.category != null) ...[
                    const SizedBox(height: 4),
                    Text(profile.category!.replaceAll('-', ' ').toUpperCase(), style: TextStyle(fontSize: 11, color: Colors.grey[600], fontWeight: FontWeight.w600, letterSpacing: 0.5)),
                  ],
                  if (profile.description.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(profile.description, style: TextStyle(fontSize: 14, color: Colors.grey[800], height: 1.4)),
                  ],
                  const SizedBox(height: 16),
                  Row(children: [
                    if (profile.phoneNumber != null)
                      Expanded(child: _contactButton(Icons.call, 'Call', () => _launchTel(profile.phoneNumber!))),
                    if (profile.phoneNumber != null) const SizedBox(width: 8),
                    if (profile.whatsapp != null)
                      Expanded(child: _contactButton(Icons.chat, 'WhatsApp', () => _launchWhatsapp(profile.whatsapp!))),
                    if (profile.whatsapp != null) const SizedBox(width: 8),
                    if (profile.address.isNotEmpty)
                      Expanded(child: _contactButton(Icons.directions, 'Directions', () => _launchMaps(profile.address))),
                  ]),
                  if (profile.website != null) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: () => launchUrl(Uri.parse(profile.website!.startsWith('http') ? profile.website! : 'https://${profile.website!}'), mode: LaunchMode.externalApplication),
                      icon: const Icon(Icons.language, size: 16),
                      label: Text(profile.website!, overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  if (profile.hours.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.access_time, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Expanded(child: Text(profile.hours, style: const TextStyle(fontSize: 13))),
                    ]),
                  ],
                  if (profile.address.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Expanded(child: Text(profile.address, style: const TextStyle(fontSize: 13))),
                    ]),
                  ],
                  if (profile.photos.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text('Photos', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 90,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: profile.photos.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, i) => ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(profile.photos[i], width: 90, height: 90, fit: BoxFit.cover)),
                      ),
                    ),
                  ],
                ]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text('Listings', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              ),
            ),
            _listingsGrid(ref),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: _reviewsSection(context, ref),
              ),
            ),
          ]);
        },
      ),
    );
  }

  Widget _contactButton(IconData icon, String label, VoidCallback onTap) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12)),
      style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
    );
  }

  Future<void> _launchTel(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _launchWhatsapp(String phone) async {
    final digits = phone.replaceAll(RegExp(r'[^0-9]'), '');
    final uri = Uri.parse('https://wa.me/$digits');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _launchMaps(String address) async {
    final uri = Uri.parse('https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(address)}');
    if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Widget _listingsGrid(WidgetRef ref) {
    final listingsAsync = ref.watch(businessListingsProvider(sellerId));
    return listingsAsync.when(
      loading: () => const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))),
      error: (e, _) => SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.all(16), child: Text('Error loading listings: $e'))),
      data: (products) {
        if (products.isEmpty) {
          return const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('No active listings yet.'))));
        }
        return SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.68),
            delegate: SliverChildBuilderDelegate((_, i) => ProductCard(product: products[i]), childCount: products.length),
          ),
        );
      },
    );
  }

  Widget _reviewsSection(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(businessReviewsProvider(sellerId));
    return reviewsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Error loading reviews: $e'),
      data: (reviews) {
        final repo = ref.read(businessRepositoryProvider);
        final avg = repo.averageRating(reviews);
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Text('Reviews', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const Spacer(),
            if (reviews.isNotEmpty) ...[
              const Icon(Icons.star, color: Colors.amber, size: 18),
              const SizedBox(width: 4),
              Text('${avg.toStringAsFixed(1)} (${reviews.length})', style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
            const SizedBox(width: 8),
            TextButton(onPressed: () => _openReviewDialog(context, ref), child: const Text('Leave a review')),
          ]),
          const SizedBox(height: 8),
          if (reviews.isEmpty)
            const Text('No reviews yet.', style: TextStyle(color: Colors.grey))
          else
            ...reviews.take(10).map((r) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Text(r.reviewerName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      Row(children: List.generate(5, (i) => Icon(i < r.rating ? Icons.star : Icons.star_border, size: 14, color: Colors.amber))),
                    ]),
                    if (r.comment.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text(r.comment)),
                  ]),
                )),
        ]);
      },
    );
  }

  void _openReviewDialog(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(businessRepositoryProvider);
    final reviewable = await repo.getReviewableOrders(sellerId);
    if (!context.mounted) return;
    if (reviewable.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You can leave a review after completing an order with this seller.')),
      );
      return;
    }
    int rating = 5;
    final commentCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Leave a Review'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) => IconButton(
                  icon: Icon(i < rating ? Icons.star : Icons.star_border, color: Colors.amber),
                  onPressed: () => setDialogState(() => rating = i + 1),
                ))),
            TextField(controller: commentCtrl, decoration: const InputDecoration(hintText: 'Share your experience...'), maxLines: 3),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                await repo.submitReview(
                  reviewedUserId: sellerId,
                  orderId: reviewable.first['id'] as String,
                  rating: rating,
                  comment: commentCtrl.text.trim(),
                );
                ref.invalidate(businessReviewsProvider(sellerId));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}
