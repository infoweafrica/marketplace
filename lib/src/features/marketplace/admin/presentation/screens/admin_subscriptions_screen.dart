import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Subscriptions list + detail + actions + plan management
class AdminSubscriptionsScreen extends ConsumerStatefulWidget {
  const AdminSubscriptionsScreen({super.key});
  @override
  ConsumerState<AdminSubscriptionsScreen> createState() =>
      _AdminSubscriptionsScreenState();
}

class _AdminSubscriptionsScreenState
    extends ConsumerState<AdminSubscriptionsScreen> {
  String _filter = 'all';
  String _search = '';
  Map<String, dynamic>? _selectedSub;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedSub != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final subsAsync = ref.watch(adminSubscriptionsProvider(null));
    return subsAsync.when(
      data: (items) {
        var filtered = items.where((s) {
          final st = s['status'] as String? ?? 'active';
          if (_filter != 'all' && st != _filter) return false;
          if (_search.isNotEmpty) {
            final uid = (s['user_id'] as String? ?? '').toLowerCase();
            final plan = (s['plan_name'] as String? ?? '').toLowerCase();
            final q = _search.toLowerCase();
            if (!uid.contains(q) && !plan.contains(q)) return false;
          }
          return true;
        }).toList();

        final activeCount = filtered
            .where((s) => s['status'] == 'active')
            .length;
        final cancelledCount = filtered
            .where((s) => s['status'] == 'cancelled')
            .length;

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('Subscriptions'),
            actions: [
              IconButton(
                icon: const Icon(Icons.list_alt),
                tooltip: 'Manage Plans',
                onPressed: _showPlansDialog,
              ),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: 'Create Subscription',
                onPressed: _showCreateSubDialog,
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () =>
                    ref.invalidate(adminSubscriptionsProvider(null)),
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
                      'Active',
                      '$activeCount',
                      Icons.check_circle,
                      Colors.green,
                      theme,
                    ),
                    const SizedBox(width: 8),
                    _miniKpi(
                      'Cancelled',
                      '$cancelledCount',
                      Icons.cancel,
                      Colors.red,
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
                          'No subscriptions found',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final s = filtered[i];
                          final st = s['status'] as String? ?? 'active';
                          final cur = s['currency'] as String? ?? 'KES';
                          final amt =
                              (s['amount_paid'] as num?)?.toDouble() ?? 0;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _statusColor(
                                st,
                              ).withValues(alpha: 0.15),
                              child: Icon(
                                Icons.card_membership,
                                color: _statusColor(st),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              s['user_id'] as String? ?? 'N/A',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${s['plan_name'] ?? 'N/A'} · ${s['billing_cycle'] ?? ''} · $cur ${amt.toStringAsFixed(0)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildStatusChip(st),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => setState(() => _selectedSub = s),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _errorView(userFacingMessage(e)),
    );
  }

  Widget _buildFilters(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by user or plan...',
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
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'MW',
                label: Text('All', style: TextStyle(fontSize: 11)),
              ),
              ButtonSegment(
                value: 'active',
                label: Text('Active', style: TextStyle(fontSize: 11)),
              ),
              ButtonSegment(
                value: 'cancelled',
                label: Text('Cancelled', style: TextStyle(fontSize: 11)),
              ),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
          ),
        ],
      ),
    );
  }

  // ─── Detail View ───
  Widget _buildDetailView(ThemeData theme) {
    final s = _selectedSub!;
    final id = s['id'] as String? ?? '';
    final st = s['status'] as String? ?? 'active';
    final cur = s['currency'] as String? ?? 'KES';
    final amt = (s['amount_paid'] as num?)?.toDouble() ?? 0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedSub = null),
        ),
        title: const Text('Subscription Detail'),
        actions: [
          if (st == 'active')
            IconButton(
              icon: const Icon(Icons.swap_horiz, color: Colors.blue),
              tooltip: 'Change Plan',
              onPressed: () => _showChangePlanDialog(id),
            ),
          if (st == 'active')
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.red),
              tooltip: 'Cancel',
              onPressed: () => _showCancelDialog(id),
            ),
          if (st != 'active')
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.green),
              tooltip: 'Renew',
              onPressed: () => _showRenewDialog(id),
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
                color: _statusColor(st).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _statusColor(st).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.card_membership,
                    color: _statusColor(st),
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status: ${st.toUpperCase()}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _statusColor(st),
                        ),
                      ),
                      Text(
                        '$cur ${amt.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AdminDetailCard(
              title: 'Subscription Details',
              items: [
                AdminDetailItem(
                  label: 'User',
                  value: s['user_id']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Plan',
                  value: s['plan_name']?.toString() ?? 'N/A',
                  highlight: true,
                ),
                AdminDetailItem(
                  label: 'Billing Cycle',
                  value: s['billing_cycle']?.toString() ?? 'monthly',
                ),
                AdminDetailItem(
                  label: 'Amount Paid',
                  value: '$cur ${amt.toStringAsFixed(2)}',
                ),
                AdminDetailItem(
                  label: 'Expires',
                  value: _fmt(s['expires_at'] ?? s['end_date']),
                ),
              ],
            ),
            const SizedBox(height: 12),
            AdminDetailCard(
              title: 'Timeline',
              items: [
                AdminDetailItem(label: 'Created', value: _fmt(s['created_at'])),
                if (s['updated_at'] != null)
                  AdminDetailItem(
                    label: 'Updated',
                    value: _fmt(s['updated_at']),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            if (st == 'active') ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showChangePlanDialog(id),
                      icon: const Icon(Icons.swap_horiz, color: Colors.blue),
                      label: const Text('Change Plan'),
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
                      onPressed: () => _showCancelDialog(id),
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      label: const Text('Cancel'),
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
            if (st != 'active')
              ElevatedButton.icon(
                onPressed: () => _showRenewDialog(id),
                icon: const Icon(Icons.refresh, color: Colors.green),
                label: const Text('Renew Subscription'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green.shade50,
                  foregroundColor: Colors.green.shade800,
                  padding: const EdgeInsets.all(16),
                  minimumSize: const Size(double.infinity, 48),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── Dialogs ───
  void _showCancelDialog(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Cancel Subscription',
        icon: Icons.cancel,
        iconColor: Colors.red,
        confirmLabel: 'Cancel Subscription',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.cancelSubscription(id);
          await _audit(repo, 'cancel_subscription', id);
          ref.invalidate(adminSubscriptionsProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedSub = null);
        },
        children: [
          const Text(
            'Cancel this subscription? The user will lose access at the end of the billing period.',
          ),
        ],
      ),
    );
  }

  void _showRenewDialog(String id) {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Renew Subscription',
        icon: Icons.refresh,
        iconColor: Colors.green,
        confirmLabel: 'Renew',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.renewSubscription(
            id,
            DateTime.now().add(const Duration(days: 30)).toIso8601String(),
          );
          await _audit(repo, 'renew_subscription', id);
          ref.invalidate(adminSubscriptionsProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedSub = null);
        },
        children: [const Text('Renew this subscription for another 30 days.')],
      ),
    );
  }

  void _showChangePlanDialog(String id) {
    final plansAsync = ref.watch(adminSubPlansProvider);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Change Plan'),
          content: _buildPlansList(plansAsync, id),
        );
      },
    );
  }

  Widget _buildPlansList(
    AsyncValue<List<Map<String, dynamic>>> plansAsync,
    String id,
  ) {
    return plansAsync.when(
      data: (plans) {
        final tiles = <Widget>[];
        for (final p in plans) {
          tiles.add(
            ListTile(
              title: Text(p['display_name']?.toString() ?? ''),
              subtitle: Text(p['description']?.toString() ?? ''),
              trailing: Text(
                '${p['currency'] ?? 'MWK'} ${((p['price_monthly'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)}/mo',
              ),
              onTap: () async {
                final repo = ref.read(adminRepositoryProvider);
                await repo.updateSubscriptionPlan(
                  id,
                  p['id'] as String? ?? '',
                  p['display_name'] as String? ?? '',
                );
                await _audit(repo, 'change_plan', id);
                ref.invalidate(adminSubscriptionsProvider(null));
                if (context.mounted) Navigator.pop(context);
                setState(() => _selectedSub = null);
              },
            ),
          );
        }
        return SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: tiles),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Error: $e'),
    );
  }

  void _showCreateSubDialog() {
    final userCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String billing = 'monthly';
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Create Subscription',
        icon: Icons.add,
        iconColor: Colors.blue,
        confirmLabel: 'Create',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.createSubscription({
            'user_id': userCtrl.text,
            'plan_name': 'Custom',
            'billing_cycle': billing,
            'amount_paid': double.tryParse(amountCtrl.text) ?? 0,
            'currency': 'MWK',
            'status': 'active',
            'country_code': 'MW',
          });
          await _audit(repo, 'create_subscription', userCtrl.text);
          ref.invalidate(adminSubscriptionsProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
        },
        children: [
          TextField(
            controller: userCtrl,
            decoration: const InputDecoration(
              labelText: 'User ID',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
                    isExpanded: true,
            initialValue: billing,
            decoration: const InputDecoration(
              labelText: 'Billing Cycle',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'monthly', child: Text('Monthly')),
              DropdownMenuItem(value: 'yearly', child: Text('Yearly')),
            ],
            onChanged: (v) {
              if (v != null) billing = v;
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: amountCtrl,
            decoration: const InputDecoration(
              labelText: 'Amount',
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
    );
  }

  void _showPlansDialog() {
    final plansAsync = ref.watch(adminSubPlansProvider);
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Row(
            children: [
              const Text('Subscription Plans'),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: _showCreatePlanDialog,
              ),
            ],
          ),
          content: SizedBox(
            width: 500,
            child: _buildPlansManagementList(plansAsync),
          ),
        );
      },
    );
  }

  Widget _buildPlansManagementList(
    AsyncValue<List<Map<String, dynamic>>> plansAsync,
  ) {
    return plansAsync.when(
      data: (plans) {
        final tiles = <Widget>[];
        for (final p in plans) {
          tiles.add(
            Card(
              child: ListTile(
                title: Text(
                  p['display_name']?.toString() ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(p['description']?.toString() ?? ''),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${p['currency'] ?? 'MWK'} ${((p['price_monthly'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)}/mo',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    if (p['is_active'] == false)
                      const Text(
                        'Disabled',
                        style: TextStyle(color: Colors.red, fontSize: 10),
                      ),
                  ],
                ),
                onTap: () => _showEditPlanDialog(p),
              ),
            ),
          );
        }
        return SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: tiles),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Text('Error: $e'),
    );
  }

  void _showCreatePlanDialog() {
    final fields = [
      AdminFormField(
        key: 'display_name',
        label: 'Plan Name',
        hint: 'Gold Seller',
      ),
      AdminFormField(
        key: 'description',
        label: 'Description',
        hint: 'Premium features',
        multiline: true,
      ),
      AdminFormField(
        key: 'price_monthly',
        label: 'Monthly Price',
        hint: '15000',
        isNumeric: true,
      ),
      AdminFormField(
        key: 'max_products',
        label: 'Max Products',
        hint: '200',
        isNumeric: true,
      ),
      AdminFormField(
        key: 'billing_cycle',
        label: 'Billing Cycle',
        type: AdminFormFieldType.dropdown,
        options: ['monthly', 'yearly'],
      ),
    ];
    showAdminFormDialog(context, title: 'Create New Plan', fields: fields).then(
      (result) {
        if (result != null) {
          final repo = ref.read(adminRepositoryProvider);
          repo.sendAdminNotification(
            userId: null,
            title: 'AUDIT: create_plan',
            body: 'Plan: ${result['display_name']}',
            type: 'audit',
            category: 'subscription',
          );
          ref.invalidate(adminSubPlansProvider);
        }
      },
    );
  }

  void _showEditPlanDialog(Map<String, dynamic> plan) {
    final fields = [
      AdminFormField(
        key: 'display_name',
        label: 'Plan Name',
        initialValue: plan['display_name']?.toString(),
      ),
      AdminFormField(
        key: 'price_monthly',
        label: 'Monthly Price',
        initialValue: plan['price_monthly']?.toString(),
        isNumeric: true,
      ),
    ];
    showAdminFormDialog(context, title: 'Edit Plan', fields: fields).then((
      result,
    ) {
      if (result != null) {
        final repo = ref.read(adminRepositoryProvider);
        repo.sendAdminNotification(
          userId: null,
          title: 'AUDIT: edit_plan',
          body: 'Plan: ${plan['id']}',
          type: 'audit',
          category: 'subscription',
        );
        ref.invalidate(adminSubPlansProvider);
      }
    });
  }

  // ─── Helpers ───
  Future<void> _audit(AdminRepository repo, String action, String id) async {
    try {
      await repo.sendAdminNotification(
        userId: null,
        title: 'AUDIT: $action',
        body: 'Entity: $id',
        type: 'audit',
        category: 'subscription',
      );
    } catch (_) {}
  }

  Widget _miniKpi(String l, String v, IconData i, Color c, ThemeData t) {
    return Expanded(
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
  }

  Color _statusColor(String s) => switch (s) {
    'active' => Colors.green,
    'cancelled' => Colors.red,
    'expired' => Colors.grey,
    _ => Colors.orange,
  };

  Widget _buildStatusChip(String s) {
    final (l, c) = switch (s) {
      'active' => ('Active', Colors.green),
      'cancelled' => ('Cancelled', Colors.red),
      'expired' => ('Expired', Colors.grey),
      _ => ('Pending', Colors.orange),
    };
    return Container(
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
  }

  Widget _errorView(String e) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48),
          Text('Error: $e'),
          ElevatedButton(
            onPressed: () => ref.invalidate(adminSubscriptionsProvider(null)),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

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
