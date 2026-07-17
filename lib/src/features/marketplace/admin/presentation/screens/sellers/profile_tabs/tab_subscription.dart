import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/admin_stats.dart';
import '../../../widgets/seller_widgets.dart';
import '../seller_dialogs.dart';

class TabSubscription extends ConsumerWidget {
  final AdminUser seller;
  const TabSubscription({super.key, required this.seller});

  static String _name(AdminUser s) =>
      s.displayName ??
      s.businessName ??
      (s.phoneNumber.isNotEmpty ? s.phoneNumber : 'Unknown');

  Color _pc(String plan) => switch (plan.toLowerCase()) {
    'enterprise' => const Color(0xFF7C3AED),
    'gold' => const Color(0xFFF59E0B),
    'silver' => const Color(0xFF6B7280),
    _ => const Color(0xFF3B82F6),
  };

  IconData _pi(String plan) => switch (plan.toLowerCase()) {
    'enterprise' => Icons.diamond,
    'gold' => Icons.star,
    'silver' => Icons.star_half,
    _ => Icons.star_outline,
  };

  String _fp(String plan) =>
      plan.isEmpty ? 'Basic' : '${plan[0].toUpperCase()}${plan.substring(1)}';

  String _fd(DateTime dt) => '${dt.day}/${dt.month}/${dt.year}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = seller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                _pc(s.subscriptionPlan).withValues(alpha: 0.15),
                _pc(s.subscriptionPlan).withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: _pc(s.subscriptionPlan).withValues(alpha: 0.3),
            ),
          ),
          child: Column(
            children: [
              Icon(
                _pi(s.subscriptionPlan),
                color: _pc(s.subscriptionPlan),
                size: 48,
              ),
              const SizedBox(height: 12),
              Text(
                _fp(s.subscriptionPlan),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: _pc(s.subscriptionPlan),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                s.subscriptionAutoRenew
                    ? 'Auto-renewal ON'
                    : 'Auto-renewal OFF',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DataCard(
          title: 'Subscription Details',
          children: [
            const SizedBox(height: 8),
            MetricRow(
              label: 'Plan',
              value: _fp(s.subscriptionPlan),
              valueColor: _pc(s.subscriptionPlan),
            ),
            MetricRow(
              label: 'Start Date',
              value: s.subscriptionStartDate != null
                  ? _fd(s.subscriptionStartDate!)
                  : 'N/A',
            ),
            MetricRow(
              label: 'End Date',
              value: s.subscriptionEndDate != null
                  ? _fd(s.subscriptionEndDate!)
                  : 'N/A',
            ),
            MetricRow(
              label: 'Status',
              value: s.suspended ? 'Suspended' : 'Active',
              valueColor: s.suspended ? Colors.red : Colors.green,
            ),
            MetricRow(
              label: 'Auto Renew',
              value: s.subscriptionAutoRenew ? 'Yes' : 'No',
            ),
          ],
        ),
        const SizedBox(height: 16),
        DataCard(
          title: 'Manage Subscription',
          children: [
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionButton(
                  label: 'Upgrade',
                  icon: Icons.arrow_upward,
                  color: Colors.green,
                  onPressed: () =>
                      showSubscriptionChangeDialog(context, ref, s, 'upgrade'),
                ),
                ActionButton(
                  label: 'Downgrade',
                  icon: Icons.arrow_downward,
                  color: Colors.orange,
                  outlined: true,
                  onPressed: () => showSubscriptionChangeDialog(
                    context,
                    ref,
                    s,
                    'downgrade',
                  ),
                ),
                ActionButton(
                  label: 'Cancel',
                  icon: Icons.cancel,
                  color: Colors.red,
                  outlined: true,
                  onPressed: () =>
                      showCancelSubscriptionDialog(context, ref, s),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}
