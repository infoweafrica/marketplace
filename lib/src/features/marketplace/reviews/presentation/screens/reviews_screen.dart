import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';
import '../providers/reviews_provider.dart';

class ReviewsScreen extends ConsumerWidget {
  const ReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: _ReviewsAppBar(),
        body: TabBarView(
          children: [
            _MyReviewsTab(),
            _PendingReviewsTab(),
            _TrustReputationTab(),
          ],
        ),
      ),
    );
  }
}

class _ReviewsAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _ReviewsAppBar();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 48);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: BackButton(),
      title: const Text('Reviews'),
      bottom: const TabBar(
        tabs: [
          Tab(text: 'Received'),
          Tab(text: 'To Give'),
          Tab(text: 'Trust'),
        ],
      ),
    );
  }
}

class _MyReviewsTab extends ConsumerWidget {
  const _MyReviewsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(myReviewsProvider);
    return reviewsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Failed to load reviews: $e')),
      data: (reviews) {
        if (reviews.isEmpty) {
          return const _EmptyReviewState(
            icon: Icons.star_border,
            title: 'No reviews yet',
            subtitle: 'Reviews from buyers and sellers will appear here.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(myReviewsProvider),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: reviews.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _ReviewTile(review: reviews[i]),
          ),
        );
      },
    );
  }
}

class _PendingReviewsTab extends ConsumerWidget {
  const _PendingReviewsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(pendingReviewsProvider);
    return ordersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Failed to load orders: $e')),
      data: (orders) {
        if (orders.isEmpty) {
          return const _EmptyReviewState(
            icon: Icons.rate_review_outlined,
            title: 'Nothing to review',
            subtitle: 'Completed orders you haven\'t reviewed yet will appear here.',
          );
        }
        return RefreshIndicator(
          onRefresh: () async => ref.invalidate(pendingReviewsProvider),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, i) => _PendingOrderTile(order: orders[i]),
          ),
        );
      },
    );
  }
}

class _PendingOrderTile extends ConsumerWidget {
  final Map<String, dynamic> order;
  const _PendingOrderTile({required this.order});

  Future<void> _openReviewDialog(BuildContext context, WidgetRef ref) async {
    int rating = 5;
    final commentCtrl = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Review ${order['seller_name'] ?? 'Seller'}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final starValue = i + 1;
                  return IconButton(
                    onPressed: () => setState(() => rating = starValue),
                    icon: Icon(
                      starValue <= rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 32,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Comment (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit')),
          ],
        ),
      ),
    );

    if (submitted != true) return;
    final sellerId = order['seller_id']?.toString();
    final orderId = order['id']?.toString();
    if (sellerId == null || orderId == null) return;

    try {
      await ref.read(reviewsRepositoryProvider).submitReview(
            reviewedUserId: sellerId,
            orderId: orderId,
            rating: rating,
            comment: commentCtrl.text.trim(),
          );
      ref.invalidate(pendingReviewsProvider);
      ref.invalidate(myReviewsProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Review submitted!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to submit review: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = (order['total_amount'] as num?)?.toDouble() ?? 0;
    final currency = order['currency']?.toString() ?? 'MWK';
    return Card(
      child: ListTile(
        title: Text(order['seller_name']?.toString() ?? 'Seller'),
        subtitle: Text(CurrencyFormatter.format(total, currency)),
        trailing: FilledButton(
          onPressed: () => _openReviewDialog(context, ref),
          child: const Text('Review'),
        ),
      ),
    );
  }
}

class _TrustReputationTab extends ConsumerWidget {
  const _TrustReputationTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(myReviewsProvider);
    return reviewsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Failed to load: $e')),
      data: (reviews) {
        if (reviews.isEmpty) {
          return const _EmptyReviewState(
            icon: Icons.verified_user_outlined,
            title: 'No reputation data yet',
            subtitle: 'Your average rating will appear here once you receive reviews.',
          );
        }
        final ratings = reviews.map((r) => (r['rating'] as num?)?.toDouble() ?? 0).toList();
        final average = ratings.reduce((a, b) => a + b) / ratings.length;
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(average.toStringAsFixed(1), style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) => Icon(
                      i < average.round() ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                    )),
              ),
              const SizedBox(height: 8),
              Text('Based on ${reviews.length} review${reviews.length == 1 ? '' : 's'}'),
            ],
          ),
        );
      },
    );
  }
}

class _EmptyReviewState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyReviewState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: Colors.grey),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final Map<String, dynamic> review;

  const _ReviewTile({required this.review});

  @override
  Widget build(BuildContext context) {
    final rating = (review['rating'] as num?)?.toInt() ?? 0;
    final comment = review['comment']?.toString() ?? '';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: List.generate(5, (i) => Icon(
                    i < rating ? Icons.star : Icons.star_border,
                    color: Colors.amber,
                    size: 18,
                  )),
            ),
            if (comment.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(comment),
            ],
          ],
        ),
      ),
    );
  }
}
