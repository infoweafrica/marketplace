import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Wallets list + detail + actions screen
class AdminWalletsScreen extends ConsumerStatefulWidget {
  const AdminWalletsScreen({super.key});
  @override
  ConsumerState<AdminWalletsScreen> createState() => _AdminWalletsScreenState();
}

class _AdminWalletsScreenState extends ConsumerState<AdminWalletsScreen> {
  String _search = '';
  String _sort = 'earned'; // earned, available, pending
  Map<String, dynamic>? _selectedWallet;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedWallet != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final async = ref.watch(adminSellerWalletsProvider);
    return async.when(
      data: (items) {
        var filtered = items.where((w) {
          if (_search.isNotEmpty) {
            final uid = (w['user_id'] as String? ?? '').toLowerCase();
            if (!uid.contains(_search.toLowerCase())) return false;
          }
          return true;
        }).toList();

        switch (_sort) {
          case 'available':
            filtered.sort(
              (a, b) => ((b['available_balance'] as num?)?.toDouble() ?? 0)
                  .compareTo((a['available_balance'] as num?)?.toDouble() ?? 0),
            );
            break;
          case 'pending':
            filtered.sort(
              (a, b) => ((b['pending_balance'] as num?)?.toDouble() ?? 0)
                  .compareTo((a['pending_balance'] as num?)?.toDouble() ?? 0),
            );
            break;
          default:
            filtered.sort(
              (a, b) => ((b['total_earned'] as num?)?.toDouble() ?? 0)
                  .compareTo((a['total_earned'] as num?)?.toDouble() ?? 0),
            );
        }

        final totalAvailable = filtered.fold<double>(
          0,
          (s, w) => s + ((w['available_balance'] as num?)?.toDouble() ?? 0),
        );

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('Seller Wallets'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(adminSellerWalletsProvider),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _miniKpi(
                      'Total Available',
                      'MWK ${totalAvailable.toStringAsFixed(0)}',
                      Icons.account_balance,
                      Colors.green,
                      theme,
                    ),
                    const SizedBox(width: 8),
                    _miniKpi(
                      'Wallets',
                      '${filtered.length}',
                      Icons.wallet,
                      Colors.blue,
                      theme,
                    ),
                  ],
                ),
              ),
              _buildFilters(theme),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No wallets found',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final w = filtered[i];
                          final cur = w['currency'] as String? ?? 'MWK';
                          final avail =
                              (w['available_balance'] as num?)?.toDouble() ?? 0;
                          final pending =
                              (w['pending_balance'] as num?)?.toDouble() ?? 0;
                          final earned =
                              (w['total_earned'] as num?)?.toDouble() ?? 0;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Colors.green.withValues(alpha: 0.15),
                              child: const Icon(
                                Icons.wallet,
                                color: Colors.green,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              w['user_id'] as String? ?? 'N/A',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '$cur ${avail.toStringAsFixed(0)} avail · ${pending.toStringAsFixed(0)} pending',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$cur ${earned.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.primary,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => setState(() => _selectedWallet = w),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _errorView(e),
    );
  }

  Widget _buildFilters(ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search by user ID...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                vertical: 8,
                horizontal: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onChanged: (v) => setState(() => _search = v),
          ),
        ),
        const SizedBox(width: 12),
        ChoiceChip(
          label: const Text('By Earned', style: TextStyle(fontSize: 11)),
          selected: _sort == 'earned',
          onSelected: (_) => setState(() => _sort = 'earned'),
        ),
        const SizedBox(width: 4),
        ChoiceChip(
          label: const Text('By Available', style: TextStyle(fontSize: 11)),
          selected: _sort == 'available',
          onSelected: (_) => setState(() => _sort = 'available'),
        ),
        const SizedBox(width: 4),
        ChoiceChip(
          label: const Text('By Pending', style: TextStyle(fontSize: 11)),
          selected: _sort == 'pending',
          onSelected: (_) => setState(() => _sort = 'pending'),
        ),
      ],
    ),
  );

  Widget _buildDetailView(ThemeData theme) {
    final w = _selectedWallet!;
    final id = w['id'] as String? ?? '';
    final cur = w['currency'] as String? ?? 'MWK';
    final avail = (w['available_balance'] as num?)?.toDouble() ?? 0;
    final pending = (w['pending_balance'] as num?)?.toDouble() ?? 0;
    final withdrawn = (w['withdrawn_balance'] as num?)?.toDouble() ?? 0;
    final earned = (w['total_earned'] as num?)?.toDouble() ?? 0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedWallet = null),
        ),
        title: Text('Wallet: ${w['user_id'] ?? 'N/A'}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune, color: Colors.blue),
            tooltip: 'Adjust Balance',
            onPressed: () => _showAdjustDialog(id),
          ),
          IconButton(
            icon: const Icon(Icons.lock, color: Colors.red),
            tooltip: 'Freeze Wallet',
            onPressed: () => _showFreezeDialog(id),
          ),
          IconButton(
            icon: const Icon(Icons.receipt_long, color: Colors.blue),
            tooltip: 'View Ledger',
            onPressed: () => {},
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
              ),
              child: Column(
                children: [
                  Text(
                    '$cur ${earned.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                  const Text(
                    'Total Earned',
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _balColumn(
                        'Available',
                        '$cur ${avail.toStringAsFixed(0)}',
                        Colors.green,
                      ),
                      _balColumn(
                        'Pending',
                        '$cur ${pending.toStringAsFixed(0)}',
                        Colors.orange,
                      ),
                      _balColumn(
                        'Withdrawn',
                        '$cur ${withdrawn.toStringAsFixed(0)}',
                        Colors.blue,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AdminDetailCard(
              title: 'Wallet Details',
              items: [
                AdminDetailItem(
                  label: 'User/Seller',
                  value: w['user_id']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Available Balance',
                  value: '$cur ${avail.toStringAsFixed(2)}',
                  highlight: true,
                ),
                AdminDetailItem(
                  label: 'Pending Balance',
                  value: '$cur ${pending.toStringAsFixed(2)}',
                ),
                AdminDetailItem(
                  label: 'Withdrawn',
                  value: '$cur ${withdrawn.toStringAsFixed(2)}',
                ),
                AdminDetailItem(
                  label: 'Total Earned',
                  value: '$cur ${earned.toStringAsFixed(2)}',
                  highlight: true,
                ),
                AdminDetailItem(
                  label: 'Last Payout',
                  value: _fmt(w['last_payout_at']),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showAdjustDialog(id),
                    icon: const Icon(Icons.tune, color: Colors.blue),
                    label: const Text('Adjust Balance'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade50,
                      foregroundColor: Colors.blue.shade800,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showFreezeDialog(id),
                    icon: const Icon(Icons.lock, color: Colors.red),
                    label: const Text('Freeze Wallet'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red.shade800,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _balColumn(String label, String value, Color color) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    ),
  );

  void _showAdjustDialog(String id) {
    final amtCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Adjust Wallet Balance',
        icon: Icons.tune,
        iconColor: Colors.blue,
        confirmLabel: 'Adjust',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          final amt = double.tryParse(amtCtrl.text) ?? 0;
          await repo.adjustWalletBalance(id, amt, descCtrl.text);
          await _audit(
            repo,
            'adjust_wallet',
            id,
            'Amount: $amt, ${descCtrl.text}',
          );
          ref.invalidate(adminSellerWalletsProvider);
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedWallet = null);
        },
        children: [
          const Text('Enter a positive amount to credit or negative to debit.'),
          const SizedBox(height: 12),
          TextField(
            controller: amtCtrl,
            decoration: const InputDecoration(
              labelText: 'Amount (+/–)',
              hintText: '5000 or -2000',
              border: OutlineInputBorder(),
            ),
            keyboardType: const TextInputType.numberWithOptions(signed: true),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descCtrl,
            decoration: const InputDecoration(
              labelText: 'Description',
              hintText: 'Bonus credit',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  void _showFreezeDialog(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Freeze Wallet',
        icon: Icons.lock,
        iconColor: Colors.red,
        confirmLabel: 'Freeze',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await _audit(repo, 'freeze_wallet', id, 'Wallet frozen');
          if (ctx.mounted) Navigator.pop(ctx);
        },
        children: [
          const Text(
            'Freeze this wallet to prevent any withdrawals or transactions.',
          ),
        ],
      ),
    );
  }

  Future<void> _audit(
    AdminRepository r,
    String a,
    String id, [
    String n = '',
  ]) async {
    try {
      await r.sendAdminNotification(
        userId: null,
        title: 'AUDIT: $a',
        body: 'Entity: $id $n',
        type: 'audit',
        category: 'wallet',
      );
    } catch (_) {}
  }

  Widget _miniKpi(String l, String v, IconData i, Color c, ThemeData t) =>
      Expanded(
        child: Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Icon(i, color: c, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v,
                        style: t.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: c,
                        ),
                      ),
                      Text(l, style: t.textTheme.labelSmall),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  Widget _errorView(e) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.error_outline, size: 48),
        Text('Error: $e'),
        ElevatedButton(
          onPressed: () => ref.invalidate(adminSellerWalletsProvider),
          child: const Text('Retry'),
        ),
      ],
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
