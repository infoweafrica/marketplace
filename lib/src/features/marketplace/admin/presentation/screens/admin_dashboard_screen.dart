import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../providers/admin_provider.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(adminStatsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(
        title: const Text('Admin Dashboard', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(icon: const Icon(Icons.notifications_outlined), onPressed: () {}),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Stats Banner
            statsAsync.when(
              data: (stats) => Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Admin Panel',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _statBox(
                          _fmtNum(stats.totalUsers),
                          'Users',
                          Icons.people,
                          const Color(0xFF3B82F6),
                        ),
                        const SizedBox(width: 10),
                        _statBox(
                          _fmtNum(stats.totalProducts),
                          'Listings',
                          Icons.shopping_bag,
                          const Color(0xFF22C55E),
                        ),
                        const SizedBox(width: 10),
                        _statBox(
                          '${stats.pendingDisputes}',
                          'Reports',
                          Icons.flag,
                          const Color(0xFFEF4444),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
            const SizedBox(height: 20),

            _sectionTitle('Quick Actions'),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _actionCard('Manage\nSellers', Icons.store, () => context.go('/admin/sellers')),
                _actionCard('Review\nProducts', Icons.inventory, () => context.go('/admin/products')),
                _actionCard('Moderate\nContent', Icons.shield, () => context.go('/admin/moderation')),
                _actionCard('View\nReports', Icons.report, () => context.go('/admin/fraud-reports')),
                _actionCard('Manage\nUsers', Icons.manage_accounts, () => context.go('/admin/users')),
                _actionCard('Analytics', Icons.analytics, () => context.go('/admin/analytics')),
                _actionCard('Orders', Icons.receipt_long, () => context.go('/admin/orders')),
                _actionCard('Payments', Icons.payments, () => context.go('/admin/payments')),
                _actionCard('Payouts', Icons.account_balance_wallet, () => context.go('/admin/payouts')),
                _actionCard('Vehicles', Icons.directions_car, () => context.go('/admin/vehicles')),
                _actionCard('Properties', Icons.home_work, () => context.go('/admin/properties')),
                _actionCard('Jobs', Icons.work, () => context.go('/admin/jobs')),
                _actionCard('Verifications', Icons.verified_user, () => context.go('/admin/verifications')),
                _actionCard('Categories', Icons.category, () => context.go('/admin/categories')),
                _actionCard('Drivers', Icons.local_shipping, () => context.go('/admin/drivers')),
                _actionCard('Wallets', Icons.wallet, () => context.go('/admin/wallets')),
                _actionCard('Subscriptions', Icons.card_membership, () => context.go('/admin/subscriptions')),
                _actionCard('Rewards', Icons.emoji_events, () => context.go('/admin/rewards')),
                _actionCard('Seller\nGrowth', Icons.trending_up, () => context.go('/admin/seller-growth')),
                _actionCard('Services', Icons.miscellaneous_services, () => context.go('/admin/services')),
                _actionCard('Social\nCommerce', Icons.live_tv, () => context.go('/admin/social-commerce')),
                _actionCard('VAT / Tax', Icons.receipt, () => context.go('/admin/vat-tax')),
              ],
            ),
            const SizedBox(height: 20),

            _sectionTitle('Recent Activity'),
            const SizedBox(height: 10),
            ...List.generate(
              5,
              (i) => Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: WeAfricaTheme.accent.withValues(alpha: 0.1),
                    child: const Icon(Icons.inventory, color: WeAfricaTheme.accent, size: 20),
                  ),
                  title: Text(
                    'New listing requires review',
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text('${5 - i} minute${i == 4 ? '' : 's'} ago'),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _statBox(String value, String label, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              value,
              style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 20),
            ),
            Text(
              label,
              style: TextStyle(color: color.withValues(alpha: 0.7), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title) => Text(
    title,
    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)),
  );

  Widget _actionCard(String label, IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: 100,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE5E5E5)),
          ),
          child: Column(
            children: [
              Icon(icon, color: WeAfricaTheme.accent, size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmtNum(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
  }
}