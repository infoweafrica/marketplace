import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Payments list + detail + actions screen
class AdminPaymentsScreen extends ConsumerStatefulWidget {
  const AdminPaymentsScreen({super.key});
  @override
  ConsumerState<AdminPaymentsScreen> createState() =>
      _AdminPaymentsScreenState();
}

class _AdminPaymentsScreenState extends ConsumerState<AdminPaymentsScreen> {
  String _filter = 'all'; // all, completed, pending, failed, refunded
  String _search = '';
  Map<String, dynamic>? _selectedPayment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedPayment != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final async = ref.watch(adminPaymentsProvider);
    return async.when(
      data: (items) {
        var filtered = items.where((p) {
          final st = p['status'] as String? ?? 'pending';
          if (_filter != 'all' && st != _filter) return false;
          if (_search.isNotEmpty) {
            final tid =
                (p['transaction_id'] as String? ?? p['id'] as String? ?? '')
                    .toLowerCase();
            final phone = (p['phone_number'] as String? ?? '').toLowerCase();
            final q = _search.toLowerCase();
            if (!tid.contains(q) && !phone.contains(q)) return false;
          }
          return true;
        }).toList();

        // KPI summary
        final totalAmount = filtered.fold<double>(
          0,
          (sum, p) => sum + ((p['amount'] as num?)?.toDouble() ?? 0),
        );
        final pending = filtered.where((p) => p['status'] == 'pending').length;
        final failed = filtered.where((p) => p['status'] == 'failed').length;
        final completed = filtered
            .where((p) => p['status'] == 'completed')
            .length;

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('Payment Transactions'),
            actions: [
              IconButton(
                icon: const Icon(Icons.file_download),
                tooltip: 'Export CSV',
                onPressed: _showExportDialog,
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(adminPaymentsProvider),
              ),
            ],
          ),
          body: Column(
            children: [
              // KPI Row
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    _miniKpi(
                      'Total Volume',
                      totalAmount.toStringAsFixed(0),
                      Icons.attach_money,
                      Colors.green,
                      theme,
                    ),
                    const SizedBox(width: 8),
                    _miniKpi(
                      'Completed',
                      '$completed',
                      Icons.check_circle,
                      Colors.blue,
                      theme,
                    ),
                    const SizedBox(width: 8),
                    _miniKpi(
                      'Pending',
                      '$pending',
                      Icons.pending,
                      Colors.orange,
                      theme,
                    ),
                    const SizedBox(width: 8),
                    _miniKpi(
                      'Failed',
                      '$failed',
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
                          'No payments found',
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
                          final tid =
                              p['transaction_id'] as String? ??
                              p['id'] as String? ??
                              '';
                          final cur = p['currency'] as String? ?? 'KES';
                          final amt = (p['amount'] as num?)?.toDouble() ?? 0;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _statusColor(
                                st,
                              ).withValues(alpha: 0.15),
                              child: Icon(
                                _statusIcon(st),
                                color: _statusColor(st),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              '#${tid.length > 12 ? tid.substring(0, 12) : tid}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontFamily: 'monospace',
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${p['phone_number'] ?? 'N/A'} · ${p['provider'] ?? ''}',
                                ),
                                Text(
                                  '$cur ${amt.toStringAsFixed(0)}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildStatusChip(st),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => setState(() => _selectedPayment = p),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48),
            Text('Error: $e'),
            ElevatedButton(
              onPressed: () => ref.invalidate(adminPaymentsProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search by transaction ID or phone...',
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
              value: 'completed',
              label: Text('Completed', style: TextStyle(fontSize: 11)),
            ),
            ButtonSegment(
              value: 'pending',
              label: Text('Pending', style: TextStyle(fontSize: 11)),
            ),
            ButtonSegment(
              value: 'failed',
              label: Text('Failed', style: TextStyle(fontSize: 11)),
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
    final p = _selectedPayment!;
    final id = p['id'] as String? ?? '';
    final st = p['status'] as String? ?? 'pending';
    final cur = p['currency'] as String? ?? 'KES';
    final amt = (p['amount'] as num?)?.toDouble() ?? 0;
    final tid = p['transaction_id'] as String? ?? id;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedPayment = null),
        ),
        title: const Text('Payment Detail'),
        actions: [
          if (st == 'pending') ...[
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              tooltip: 'Verify Payment',
              onPressed: () => _showVerifyDialog(id),
            ),
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.red),
              tooltip: 'Mark Failed',
              onPressed: () => _showFailDialog(id),
            ),
          ],
          if (st == 'completed')
            IconButton(
              icon: const Icon(Icons.undo, color: Colors.orange),
              tooltip: 'Refund',
              onPressed: () => _showRefundDialog(id),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner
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
                        '$cur $amt',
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

            // Transaction Details
            AdminDetailCard(
              title: 'Transaction Information',
              items: [
                AdminDetailItem(label: 'Transaction ID', value: tid),
                AdminDetailItem(
                  label: 'Provider Reference',
                  value:
                      p['provider_reference']?.toString() ??
                      p['reference']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Payment Provider',
                  value: p['provider']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Phone Number',
                  value: p['phone_number']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Amount',
                  value: '$cur ${amt.toStringAsFixed(2)}',
                  highlight: true,
                ),
                AdminDetailItem(
                  label: 'Fee',
                  value: p['fee'] != null
                      ? '$cur ${(p['fee'] as num).toDouble().toStringAsFixed(2)}'
                      : 'N/A',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Order & Buyer Info
            AdminDetailCard(
              title: 'Order & Customer',
              items: [
                AdminDetailItem(
                  label: 'Order ID',
                  value: p['order_id']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Buyer',
                  value:
                      p['buyer_name']?.toString() ??
                      p['phone_number']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Seller',
                  value:
                      p['seller_name']?.toString() ??
                      p['seller_id']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Payment Method',
                  value: p['payment_method']?.toString() ?? 'Mobile Money',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Raw Provider Response
            if (p['raw_response'] != null) ...[
              AdminDetailCard(
                title: 'Provider Response',
                items: [
                  AdminDetailItem(
                    label: 'Raw Response',
                    value: p['raw_response']?.toString() ?? '',
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // Audit
            AdminDetailCard(
              title: 'Timeline',
              items: [
                AdminDetailItem(label: 'Created', value: _fmt(p['created_at'])),
                if (p['verified_at'] != null)
                  AdminDetailItem(
                    label: 'Verified',
                    value: _fmt(p['verified_at']),
                  ),
                if (p['updated_at'] != null)
                  AdminDetailItem(
                    label: 'Last Updated',
                    value: _fmt(p['updated_at']),
                  ),
              ],
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                if (st == 'pending') ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showVerifyDialog(id),
                      icon: const Icon(Icons.check_circle, color: Colors.green),
                      label: const Text('Verify Payment'),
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
                      onPressed: () => _showFailDialog(id),
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      label: const Text('Mark Failed'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.shade50,
                        foregroundColor: Colors.red.shade800,
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                ],
                if (st == 'completed') ...[
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showRefundDialog(id),
                      icon: const Icon(Icons.undo, color: Colors.orange),
                      label: const Text('Process Refund'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange.shade50,
                        foregroundColor: Colors.orange.shade800,
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                ],
                if (st == 'failed')
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showVerifyDialog(id),
                      icon: const Icon(Icons.refresh, color: Colors.blue),
                      label: const Text('Retry Verification'),
                      style: ElevatedButton.styleFrom(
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

  // ─── Dialogs ───
  void _showVerifyDialog(String id) {
    final notesCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Verify Payment',
        icon: Icons.check_circle,
        iconColor: Colors.green,
        confirmLabel: 'Verify',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.verifyPayment(id);
          await _recordAudit(repo, 'verify_payment', id, notesCtrl.text);
          ref.invalidate(adminPaymentsProvider);
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedPayment = null);
        },
        children: [
          const Text(
            'Confirm that this payment has been received and verified with the payment provider.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: notesCtrl,
            decoration: const InputDecoration(
              labelText: 'Verification Notes',
              hintText: 'Payment confirmed by provider',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showFailDialog(String id) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Mark Payment as Failed',
        icon: Icons.cancel,
        iconColor: Colors.red,
        confirmLabel: 'Mark Failed',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.markPaymentFailed(id, reasonCtrl.text);
          await _recordAudit(repo, 'mark_payment_failed', id, reasonCtrl.text);
          ref.invalidate(adminPaymentsProvider);
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedPayment = null);
        },
        children: [
          const Text(
            'Mark this payment as failed. This may trigger a notification to the user.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Failure Reason',
              hintText: 'Provider returned error',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showRefundDialog(String id) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Process Refund',
        icon: Icons.undo,
        iconColor: Colors.orange,
        confirmLabel: 'Refund',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.refundPayment(id, reasonCtrl.text);
          await _recordAudit(repo, 'refund_payment', id, reasonCtrl.text);
          ref.invalidate(adminPaymentsProvider);
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedPayment = null);
        },
        children: [
          const Text(
            'Process a refund for this payment. This action cannot be undone.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Refund Reason',
              hintText: 'Customer request',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Export Payments',
        icon: Icons.file_download,
        iconColor: Colors.blue,
        confirmLabel: 'Export',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await _recordAudit(repo, 'export_payments', 'all', 'Format: csv');
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Export started. You will be notified when ready.',
                ),
              ),
            );
          }
        },
        children: [
          const Text('Export payment data as CSV or PDF report.'),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
                    isExpanded: true,
            initialValue: 'csv',
            decoration: const InputDecoration(
              labelText: 'Format',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'csv', child: Text('CSV')),
              DropdownMenuItem(value: 'pdf', child: Text('PDF')),
            ],
            onChanged: (_) {},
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
        category: 'payment',
      );
    } catch (_) {}
  }

  // ─── Helpers ───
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
    'failed' => Colors.red,
    'refunded' => Colors.orange,
    'settled' => Colors.green,
    _ => Colors.grey,
  };

  IconData _statusIcon(String st) => switch (st) {
    'completed' => Icons.check_circle,
    'failed' => Icons.cancel,
    'refunded' => Icons.undo,
    'settled' => Icons.verified,
    _ => Icons.pending,
  };

  Widget _buildStatusChip(String st) {
    final (label, color) = switch (st) {
      'completed' => ('Completed', Colors.green),
      'failed' => ('Failed', Colors.red),
      'refunded' => ('Refunded', Colors.orange),
      'pending' => ('Pending', Colors.grey),
      _ => (st, Colors.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  String _fmt(dynamic d) {
    if (d == null) return 'N/A';
    try {
      final dt = d is DateTime ? d : DateTime.parse(d.toString());
      return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return d.toString();
    }
  }
}
