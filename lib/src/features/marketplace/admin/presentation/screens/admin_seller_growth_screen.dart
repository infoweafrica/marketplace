import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';

/// Seller Growth admin: tiers, achievements, leaderboard
class AdminSellerGrowthScreen extends ConsumerStatefulWidget {
  const AdminSellerGrowthScreen({super.key});
  @override
  ConsumerState<AdminSellerGrowthScreen> createState() =>
      _AdminSellerGrowthScreenState();
}

class _AdminSellerGrowthScreenState
    extends ConsumerState<AdminSellerGrowthScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('Seller Growth'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.auto_awesome), text: 'Tiers'),
            Tab(icon: Icon(Icons.emoji_events), text: 'Badges'),
            Tab(icon: Icon(Icons.leaderboard), text: 'Top Sellers'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildTiersTab(theme),
          _buildBadgesTab(theme),
          _buildLeaderboardTab(theme),
        ],
      ),
    );
  }

  // ═══ Tiers Tab ═══
  Widget _buildTiersTab(ThemeData theme) {
    final async = ref.watch(adminSellerTiersProvider);
    return async.when(
      data: (tiers) => ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: tiers.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (ctx, i) {
          final t = tiers[i];
          final color = _tierColor(t['name'] as String? ?? '');
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: color.withValues(alpha: 0.3)),
            ),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.15),
                child: Icon(Icons.star, color: color, size: 24),
              ),
              title: Text(
                t['display_name'] as String? ?? '',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: color,
                ),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Min ${t['min_sales'] ?? 0} sales · ${t['min_rating'] ?? 0}+ rating · ${t['min_products'] ?? 0} products',
                  ),
                  if (((t['commission_discount_pct'] as num?)?.toDouble() ??
                          0) >
                      0)
                    Text(
                      '${t['commission_discount_pct']}% commission discount',
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  Text(
                    '${t['max_listings'] ?? 0} max listings · ${t['featured_slots'] ?? 0} featured slots · +${t['priority_boost'] ?? 0} search boost',
                  ),
                ],
              ),
              trailing: PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, size: 18),
                onSelected: (act) {
                  if (act == 'edit') _showEditTierDialog(t);
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit Requirements'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  void _showEditTierDialog(Map<String, dynamic> tier) {
    final salesCtrl = TextEditingController(
      text: tier['min_sales']?.toString() ?? '',
    );
    final ratingCtrl = TextEditingController(
      text: tier['min_rating']?.toString() ?? '',
    );
    final productsCtrl = TextEditingController(
      text: tier['min_products']?.toString() ?? '',
    );
    final commissionCtrl = TextEditingController(
      text: tier['commission_discount_pct']?.toString() ?? '',
    );
    final maxListingsCtrl = TextEditingController(
      text: tier['max_listings']?.toString() ?? '',
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit: ${tier['display_name'] ?? 'Tier'}'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: salesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Min Sales',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: ratingCtrl,
                decoration: const InputDecoration(
                  labelText: 'Min Rating',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: productsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Min Products',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: commissionCtrl,
                decoration: const InputDecoration(
                  labelText: 'Commission Discount %',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: maxListingsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Max Listings',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await _audit(
                ref.read(adminRepositoryProvider),
                'edit_tier',
                tier['id'] as String? ?? '',
              );
              if (ctx.mounted) Navigator.pop(ctx);
              ref.invalidate(adminSellerTiersProvider);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // ═══ Badges Tab ═══
  Widget _buildBadgesTab(ThemeData theme) {
    final async = ref.watch(adminAchievementBadgesProvider);
    return async.when(
      data: (badges) => GridView.count(
        crossAxisCount: 3,
        padding: const EdgeInsets.all(12),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 2,
        children: badges.map((b) {
          final cat = b['category'] as String? ?? 'sales';
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      Text(
                        b['icon_emoji'] as String? ?? '🏆',
                        style: const TextStyle(fontSize: 24),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b['display_name'] as String? ?? '',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              b['description'] as String? ?? '',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Colors.grey,
                              ),
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildChip(cat, _catColor(cat)),
                      const Spacer(),
                      Text(
                        '+${b['reward_coins'] ?? 0} 🪙',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  // ═══ Leaderboard Tab ═══
  Widget _buildLeaderboardTab(ThemeData theme) {
    final async = ref.watch(adminSellerLeaderboardProvider);
    return async.when(
      data: (entries) => ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: entries.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (ctx, i) {
          final e = entries[i];
          final rank = e['rank'] as int? ?? (i + 1);
          final medal = rank == 1
              ? '🥇'
              : rank == 2
              ? '🥈'
              : rank == 3
              ? '🥉'
              : '$rank';
          return ListTile(
            leading: CircleAvatar(
              backgroundColor: rank <= 3
                  ? Colors.amber.withValues(alpha: 0.15)
                  : Colors.grey.withValues(alpha: 0.1),
              child: Text(medal, style: const TextStyle(fontSize: 20)),
            ),
            title: Text(
              e['seller_name'] as String? ??
                  e['seller_id'] as String? ??
                  'Unknown',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${e['total_sales'] ?? 0} sales · Score: ${e['score'] ?? 0}',
            ),
            trailing: Text(
              '#$rank',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: rank <= 3 ? Colors.amber.shade800 : Colors.grey,
              ),
            ),
          );
        },
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Future<void> _audit(AdminRepository r, String a, String id) async {
    try {
      await r.sendAdminNotification(
        userId: null,
        title: 'AUDIT: $a',
        body: 'Entity: $id',
        type: 'audit',
        category: 'growth',
      );
    } catch (_) {}
  }

  Color _tierColor(String n) => switch (n) {
    'bronze' => const Color(0xFFCD7F32),
    'silver' => const Color(0xFFC0C0C0),
    'gold' => const Color(0xFFFFD700),
    'platinum' => const Color(0xFFE5E4E2),
    _ => Colors.grey,
  };
  Color _catColor(String c) => switch (c) {
    'sales' => Colors.green,
    'trust' => Colors.blue,
    'social' => Colors.purple,
    'delivery' => Colors.brown,
    'engagement' => Colors.orange,
    _ => Colors.grey,
  };
  Widget _buildChip(String l, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      l,
      style: TextStyle(color: c, fontSize: 9, fontWeight: FontWeight.w600),
    ),
  );
  String _fmt(dynamic d) {
    if (d == null) return 'N/A';
    try {
      final dt = d is DateTime ? d : DateTime.parse(d.toString());
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return d.toString();
    }
  }
}
