import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/admin_stats.dart';
import '../../../widgets/seller_widgets.dart';

class TabPerformance extends ConsumerWidget {
  final AdminUser seller;
  const TabPerformance({super.key, required this.seller});

  String _fn(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }

  String _fd(double d) {
    if (d >= 1000000) return '${(d / 1000000).toStringAsFixed(1)}M';
    if (d >= 1000) return '${(d / 1000).toStringAsFixed(1)}K';
    return d.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = seller;
    return DataCard(
      title: 'Seller Performance Metrics',
      children: [
        const SizedBox(height: 8),
        MetricRow(label: 'Total Listings', value: s.productsCount.toString()),
        MetricRow(label: 'Total Views', value: _fn(s.totalViews)),
        MetricRow(label: 'Total Shares', value: _fn(s.totalShares)),
        MetricRow(label: 'Total Favorites', value: _fn(s.totalFavorites)),
        const Divider(height: 20),
        MetricRow(
          label: 'Products Sold',
          value: _fn(s.productsSold),
          valueColor: Colors.green,
        ),
        MetricRow(
          label: 'Conversion Rate',
          value: '${s.conversionRate.toStringAsFixed(1)}%',
          valueColor: const Color(0xFF6366F1),
        ),
        const Divider(height: 20),
        MetricRow(
          label: 'Revenue Generated',
          value: 'KSH ${_fd(s.totalRevenueGenerated)}',
          valueColor: Colors.green,
          isCurrency: true,
        ),
        MetricRow(
          label: 'Sponsored Revenue',
          value: 'KSH ${_fd(s.sponsoredRevenue)}',
          valueColor: const Color(0xFF8B5CF6),
          isCurrency: true,
        ),
      ],
    );
  }
}
