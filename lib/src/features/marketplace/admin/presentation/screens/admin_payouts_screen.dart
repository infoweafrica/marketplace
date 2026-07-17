import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Payouts list + detail + actions screen
class AdminPayoutsScreen extends ConsumerStatefulWidget {
  const AdminPayoutsScreen({super.key});
  @override
  ConsumerState<AdminPayoutsScreen> createState() => _AdminPayoutsScreenState();
}

class _AdminPayoutsScreenState extends ConsumerState<AdminPayoutsScreen> {
  String _filter = 'all';
  String _search = '';
  Map<String, dynamic>? _selectedPayout;
  bool _showWithdrawals = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedPayout != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final payoutsAsync = ref.watch(adminPayoutsProvider(null));
    final withdrawalsAsync = ref.watch(adminWithdrawalsProvider(null));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: Text(
          _showWithdrawals ? 'Withdrawal Requests' : 'Seller Payouts',
        ),
        actions: [
          IconButton(
            icon: Icon(
              _showWithdrawals
                  ? Icons.account_balance_wallet
                  : Icons.monetization_on,
            ),
            tooltip: _showWithdrawals ? 'Show Payouts' : 'Show Withdrawals',
            onPressed: () =>
                setState(() => _showWithdrawals = !_showWithdrawals),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(adminPayoutsProvider(null));
              ref.invalidate(adminWithdrawalsProvider(null));
            },
          ),
        ],
      ),
      body: _showWithdrawals
          ? _buildWithdrawalsList(theme, withdrawalsAsync)
          : _buildPayoutsList(theme, payoutsAsync),
    );
  }

  Widget _buildPayoutsList(
    ThemeData theme,
    AsyncValue<List<Map<String, dynamic>>> async,
  ) {
    return async.when(
      data: (items) => _buildItemsList(theme, items, isPayout: true),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48),
            Text('Error: $e'),
            ElevatedButton(
              onPressed: () => ref.invalidate(adminPayoutsProvider(null)),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWithdrawalsList(
    ThemeData theme,
    AsyncValue<List<Map<String, dynamic>>> async,
  ) {
    return async.when(
      data: (items) => _buildItemsList(theme, items, isPayout: false),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48),
            Text('Error: $e'),
            ElevatedButton(
              onPressed: () => ref.invalidate(adminWithdrawalsProvider(null)),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItemsList(
    ThemeData theme,
    List<Map<String, dynamic>> items, {
    required bool isPayout,
  }) {
    var filtered = items.where((p) {
      final st = p['status'] as String? ?? 'pending';
      if (_filter != 'all' && st != _filter) return false;
      if (_search.isNotEmpty) {
        final uid = (p['user_id'] as String? ?? p['seller_id'] as String? ?? '')
            .toLowerCase();
        if (!uid.contains(_search.toLowerCase())) return false;
      }
      return true;
    }).toList();

    final totalAmount = filtered.fold<double>(
      0,
      (sum, p) => sum + ((p['amount'] as num?)?.toDouble() ?? 0),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              _miniKpi(
                'Total',
                totalAmount.toStringAsFixed(0),
                Icons.attach_money,
                Colors.green,
                theme,
              ),
              const SizedBox(width: 8),
              _miniKpi(
                'Pending',
                '${filtered.where((p) => p['status'] == 'pending').length}',
                Icons.pending,
                Colors.orange,
                theme,
              ),
              const SizedBox(width: 8),
              _miniKpi(
                'Completed',
                '${filtered.where((p) => p['status'] == 'completed').length}',
                Icons.check_circle,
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
                    'No ${isPayout ? 'payouts' : 'withdrawals'} found',
                    style: theme.textTheme.bodyLarge,
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (ctx, i) {
                    final p = filtered[i];
                    final st = p['status'] as String? ?? 'pending';
                    final cur = p['currency'] as String? ?? 'KES';
                    final amt = (p['amount'] as num?)?.toDouble() ?? 0;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _statusColor(st).withValues(alpha: 0.15),
                        child: Icon(
                          _statusIcon(st),
                          color: _statusColor(st),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        p['user_id'] as String? ??
                            p['seller_id'] as String? ??
                            'N/A',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        '$cur ${amt.toStringAsFixed(0)} · ${p['payout_method'] as String? ?? p['method'] as String? ?? 'N/A'}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildStatusChip(st),
                          const SizedBox(width: 8),
                          const Icon(Icons.chevron_right),
                        ],
                      ),
                      onTap: () => setState(() => _selectedPayout = p),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildFilters(ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search by user...',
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
              value: 'pending',
              label: Text('Pending', style: TextStyle(fontSize: 11)),
            ),
            ButtonSegment(
              value: 'completed',
              label: Text('Done', style: TextStyle(fontSize: 11)),
            ),
          ],
          selected: {_filter},
          onSelectionChanged: (s) => setState(() => _filter = s.first),
          style: ButtonStyle(visualDensity: VisualDensity.compact),
        ),
      ],
    ),
  );

  // ─── Detail View ───
  Widget _buildDetailView(ThemeData theme) {
    final p = _selectedPayout!;
    final id = p['id'] as String? ?? '';
    final st = p['status'] as String? ?? 'pending';
    final cur = p['currency'] as String? ?? 'KES';
    final amt = (p['amount'] as num?)?.toDouble() ?? 0;
    final isWithdrawal = p.containsKey('fee');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedPayout = null),
        ),
        title: Text(isWithdrawal ? 'Withdrawal Detail' : 'Payout Detail'),
        actions: [
          if (st == 'pending') ...[
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              tooltip: 'Approve',
              onPressed: () => _showApproveDialog(id, isWithdrawal),
            ),
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.red),
              tooltip: 'Reject',
              onPressed: () => _showRejectDialog(id, isWithdrawal),
            ),
          ],
          if (st == 'pending' && !isWithdrawal)
            IconButton(
              icon: const Icon(Icons.upload, color: Colors.blue),
              tooltip: 'Upload Proof',
              onPressed: () => _showUploadProofDialog(id),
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
                  Icon(_statusIcon(st), color: _statusColor(st), size: 32),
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
              title: 'Details',
              items: [
                AdminDetailItem(
                  label: 'User/Seller',
                  value:
                      p['user_id'] as String? ??
                      p['seller_id'] as String? ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Amount',
                  value: '$cur ${amt.toStringAsFixed(2)}',
                  highlight: true,
                ),
                if (isWithdrawal) ...[
                  AdminDetailItem(
                    label: 'Fee',
                    value:
                        '$cur ${((p['fee'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)}',
                  ),
                  AdminDetailItem(
                    label: 'Net Amount',
                    value:
                        '$cur ${((p['net_amount'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)}',
                  ),
                ],
                AdminDetailItem(
                  label: 'Method',
                  value:
                      p['payout_method'] as String? ??
                      p['method'] as String? ??
                      'N/A',
                ),
                if (p['reference'] != null)
                  AdminDetailItem(
                    label: 'Reference',
                    value: p['reference'].toString(),
                  ),
                if (p['notes'] != null)
                  AdminDetailItem(label: 'Notes', value: p['notes'].toString()),
              ],
            ),
            const SizedBox(height: 12),
            AdminDetailCard(
              title: 'Timeline',
              items: [
                AdminDetailItem(label: 'Created', value: _fmt(p['created_at'])),
                if (p['processed_at'] != null)
                  AdminDetailItem(
                    label: 'Processed',
                    value: _fmt(p['processed_at']),
                  ),
                if (p['updated_at'] != null)
                  AdminDetailItem(
                    label: 'Updated',
                    value: _fmt(p['updated_at']),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            if (st == 'pending') ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showApproveDialog(id, isWithdrawal),
                      icon: const Icon(Icons.check_circle, color: Colors.green),
                      label: Text(
                        isWithdrawal ? 'Approve Withdrawal' : 'Approve Payout',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green.shade50,
                        foregroundColor: Colors.green.shade800,
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showRejectDialog(id, isWithdrawal),
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      label: const Text('Reject'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade50,
                        foregroundColor: Colors.red.shade800,
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: () => _showUploadProofDialog(id),
                  icon: const Icon(Icons.upload),
                  label: const Text('Upload Proof of Payment'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── Dialogs ───
  void _showApproveDialog(String id, bool isWithdrawal) {
    final notesCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: isWithdrawal ? 'Approve Withdrawal' : 'Approve Payout',
        icon: Icons.check_circle,
        iconColor: Colors.green,
        confirmLabel: 'Approve',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          if (isWithdrawal) {
            await repo.approveWithdrawal(id);
          } else {
            await repo.processPayout(id);
          }
          await _recordAudit(
            repo,
            isWithdrawal ? 'approve_withdrawal' : 'approve_payout',
            id,
            notesCtrl.text,
          );
          ref.invalidate(adminPayoutsProvider(null));
          ref.invalidate(adminWithdrawalsProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedPayout = null);
        },
        children: [
          Text(
            isWithdrawal
                ? 'Approve this withdrawal request.'
                : 'Approve this payout and mark as paid.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notesCtrl,
            decoration: const InputDecoration(
              labelText: 'Notes',
              hintText: 'Payment sent via mobile money',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(String id, bool isWithdrawal) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: isWithdrawal ? 'Reject Withdrawal' : 'Reject Payout',
        icon: Icons.cancel,
        iconColor: Colors.red,
        confirmLabel: 'Reject',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          if (isWithdrawal) {
            await repo.rejectWithdrawal(id, reasonCtrl.text);
          }
          await _recordAudit(
            repo,
            isWithdrawal ? 'reject_withdrawal' : 'reject_payout',
            id,
            reasonCtrl.text,
          );
          ref.invalidate(adminPayoutsProvider(null));
          ref.invalidate(adminWithdrawalsProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedPayout = null);
        },
        children: [
          TextField(
            controller: reasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'Insufficient balance',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showUploadProofDialog(String id) {
    final refCtrl = TextEditingController(
      text: 'PAY-${DateTime.now().millisecondsSinceEpoch}',
    );
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Upload Payment Proof',
        icon: Icons.upload,
        iconColor: Colors.blue,
        confirmLabel: 'Mark as Paid',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.processPayout(id);
          await _recordAudit(
            repo,
            'upload_proof_payout',
            id,
            'Ref: ${refCtrl.text}',
          );
          ref.invalidate(adminPayoutsProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedPayout = null);
        },
        children: [
          TextField(
            controller: refCtrl,
            decoration: const InputDecoration(
              labelText: 'Payment Reference',
              hintText: 'PAY-001',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Note: File upload is managed via Supabase storage. Enter the reference for now.',
          ),
        ],
      ),
    );
  }

  Future<void> _recordAudit(
    AdminRepository repo,
    String action,
    String entityId,
    String notes,
  ) async {
    try {
      await repo.sendAdminNotification(
        userId: null,
        title: 'AUDIT: $action',
        body: 'Entity: $entityId, Notes: $notes',
        type: 'audit',
        category: 'payout',
      );
    } catch (_) {}
  }

  Widget _miniKpi(
    String label,
    String value,
    IconData icon,
    Color color,
    ThemeData theme,
  ) => Expanded(
    child: Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(label, style: theme.textTheme.labelSmall),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
  Color _statusColor(String st) => switch (st) {
    'completed' => Colors.green,
    'rejected' => Colors.red,
    _ => Colors.orange,
  };
  IconData _statusIcon(String st) => switch (st) {
    'completed' => Icons.check_circle,
    'rejected' => Icons.cancel,
    _ => Icons.pending,
  };
  Widget _buildStatusChip(String st) {
    final (l, c) = switch (st) {
      'completed' => ('Completed', Colors.green),
      'rejected' => ('Rejected', Colors.red),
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
