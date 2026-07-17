import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/admin_stats.dart';
import '../../../widgets/seller_widgets.dart';

class TabWallet extends ConsumerWidget {
  final AdminUser seller;
  const TabWallet({super.key, required this.seller});

  String _fd(double d) {
    if (d >= 1000000) return '${(d / 1000000).toStringAsFixed(1)}M';
    if (d >= 1000) return '${(d / 1000).toStringAsFixed(1)}K';
    return d.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = seller;
    return DataCard(
      title: 'Seller Wallet & Revenue',
      children: [
        const SizedBox(height: 8),
        _row(
          'Wallet Balance',
          'KSH ${_fd(s.walletBalance)}',
          const Color(0xFF22C55E),
        ),
        const Divider(height: 16),
        _row(
          'Promotion Spending',
          'KSH ${_fd(s.promotionSpending)}',
          const Color(0xFFF59E0B),
        ),
        _row(
          'Subscription Spending',
          'KSH ${_fd(s.subscriptionSpending)}',
          const Color(0xFF06B6D4),
        ),
        _row(
          'Total Revenue',
          'KSH ${_fd(s.totalRevenueGenerated)}',
          const Color(0xFF22C55E),
        ),
        const Divider(height: 16),
        _row('VAT Paid', 'KSH ${_fd(s.vatPaid)}', const Color(0xFF6366F1)),
        _row(
          'Pending Payments',
          'KSH ${_fd(s.pendingPayments)}',
          const Color(0xFFF97316),
        ),
      ],
    );
  }

  Widget _row(String label, String value, Color color) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    ),
  );
}
