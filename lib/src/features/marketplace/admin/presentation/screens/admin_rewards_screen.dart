import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/admin_provider.dart';

/// Rewards & Gamification admin: coins, referrals, daily rewards, streaks
class AdminRewardsScreen extends ConsumerStatefulWidget {
  const AdminRewardsScreen({super.key});
  @override
  ConsumerState<AdminRewardsScreen> createState() => _AdminRewardsScreenState();
}

class _AdminRewardsScreenState extends ConsumerState<AdminRewardsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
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
        title: const Text('Rewards System'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.monetization_on_outlined), text: 'Coins'),
            Tab(icon: Icon(Icons.calendar_month), text: 'Daily'),
            Tab(icon: Icon(Icons.people), text: 'Referrals'),
            Tab(icon: Icon(Icons.local_fire_department), text: 'Streaks'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCoinsTab(theme),
          _buildDailyRewardsTab(theme),
          _buildReferralsTab(theme),
          _buildStreaksTab(theme),
        ],
      ),
    );
  }

  // ═══ Coins Tab ═══
  Widget _buildCoinsTab(ThemeData theme) {
    final async = ref.watch(adminCoinTransactionsProvider);
    return async.when(
      data: (txns) => txns.isEmpty
          ? Center(
              child: Text(
                'No coin transactions yet',
                style: theme.textTheme.bodyLarge,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: txns.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final t = txns[i];
                final isEarned = t['transaction_type'] == 'earned';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: (isEarned ? Colors.green : Colors.red)
                        .withValues(alpha: 0.15),
                    child: Icon(
                      isEarned ? Icons.add_circle : Icons.remove_circle,
                      color: isEarned ? Colors.green : Colors.red,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    t['user_id'] as String? ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${t['source'] ?? ''} · ${t['description'] ?? ''}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '${isEarned ? '+' : ''}${t['amount'] ?? 0} 🪙',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isEarned ? Colors.green : Colors.red,
                        ),
                      ),
                      Text(
                        _fmt(t['created_at']),
                        style: const TextStyle(fontSize: 9, color: Colors.grey),
                      ),
                    ],
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  // ═══ Daily Rewards Tab ═══
  Widget _buildDailyRewardsTab(ThemeData theme) {
    final async = ref.watch(adminDailyRewardsConfigProvider);
    return async.when(
      data: (rewards) => GridView.count(
        crossAxisCount: 5,
        padding: const EdgeInsets.all(12),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.0,
        children: rewards.map((r) {
          final hasBonus = r['bonus_type'] != null;
          return Card(
            elevation: 0,
            color: hasBonus ? Colors.amber.shade50 : null,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: hasBonus ? Colors.amber : Colors.grey.shade200,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Day ${r['day_number'] ?? ''}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '+${r['coin_reward'] ?? 0}',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.amber.shade800,
                      fontSize: 16,
                    ),
                  ),
                  Text('🪙', style: const TextStyle(fontSize: 12)),
                  if (hasBonus) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.deepOrange.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        r['bonus_description'] as String? ?? 'Bonus',
                        style: const TextStyle(
                          fontSize: 7,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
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

  // ═══ Referrals Tab ═══
  Widget _buildReferralsTab(ThemeData theme) {
    final async = ref.watch(adminReferralsProvider);
    return async.when(
      data: (refs) => refs.isEmpty
          ? Center(
              child: Text('No referrals yet', style: theme.textTheme.bodyLarge),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: refs.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final r = refs[i];
                final rewarded = r['reward_given'] == true;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: (rewarded ? Colors.green : Colors.orange)
                        .withValues(alpha: 0.15),
                    child: Icon(
                      Icons.people,
                      color: rewarded ? Colors.green : Colors.orange,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    '${r['referrer_id'] ?? '?'} → ${r['referred_id'] ?? '?'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Code: ${r['referral_code'] ?? ''} · ${r['status'] ?? 'pending'}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildChip(
                        r['status'] as String? ?? 'pending',
                        _refStatusColor(r['status'] as String? ?? 'pending'),
                      ),
                      if (rewarded)
                        Text(
                          '+${r['reward_coins'] ?? 0} 🪙',
                          style: const TextStyle(
                            fontSize: 9,
                            color: Colors.green,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  // ═══ Streaks Tab ═══
  Widget _buildStreaksTab(ThemeData theme) {
    final async = ref.watch(adminSalesStreaksProvider);
    return async.when(
      data: (streaks) => streaks.isEmpty
          ? Center(
              child: Text(
                'No sales streaks data yet',
                style: theme.textTheme.bodyLarge,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: streaks.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final s = streaks[i];
                final current = s['current_streak'] as int? ?? 0;
                final longest = s['longest_streak'] as int? ?? 0;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepOrange.withValues(alpha: 0.15),
                    child: const Icon(
                      Icons.local_fire_department,
                      color: Colors.deepOrange,
                      size: 24,
                    ),
                  ),
                  title: Text(
                    s['seller_id'] as String? ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Current: $current days · Longest: $longest days · Bonus: ${s['streak_bonus_coins'] ?? 0} 🪙',
                  ),
                  trailing: Text(
                    '$current 🔥',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: current >= 7
                          ? Colors.red
                          : current >= 3
                          ? Colors.deepOrange
                          : Colors.grey,
                    ),
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  Color _refStatusColor(String s) => switch (s) {
    'rewarded' => Colors.green,
    'joined' => Colors.blue,
    'verified' => Colors.teal,
    _ => Colors.orange,
  };
  Widget _buildChip(String l, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      l,
      style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w600),
    ),
  );
  String _fmt(dynamic d) {
    if (d == null) return '';
    try {
      final dt = d is DateTime ? d : DateTime.parse(d.toString());
      return '${dt.day}/${dt.month}';
    } catch (_) {
      return '';
    }
  }
}
