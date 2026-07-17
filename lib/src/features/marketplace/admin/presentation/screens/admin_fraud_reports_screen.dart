import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Fraud Reports list + detail + actions screen
class AdminFraudReportsScreen extends ConsumerStatefulWidget {
  const AdminFraudReportsScreen({super.key});
  @override
  ConsumerState<AdminFraudReportsScreen> createState() =>
      _AdminFraudReportsScreenState();
}

class _AdminFraudReportsScreenState
    extends ConsumerState<AdminFraudReportsScreen> {
  String _filter = 'all'; // all, pending, investigating, confirmed, dismissed
  String _severity = 'all'; // all, low, medium, high, critical
  String _search = '';
  Map<String, dynamic>? _selectedReport;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedReport != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final async = ref.watch(adminFraudReportsProvider);
    return async.when(
      data: (items) {
        var filtered = items.where((f) {
          final st = f['status'] as String? ?? 'pending';
          final sv = f['severity'] as String? ?? 'medium';
          if (_filter != 'all' && st != _filter) return false;
          if (_severity != 'all' && sv != _severity) return false;
          if (_search.isNotEmpty) {
            final uid = (f['reported_user_id'] as String? ?? '').toLowerCase();
            final reason = (f['reason'] as String? ?? '').toLowerCase();
            final q = _search.toLowerCase();
            if (!uid.contains(q) && !reason.contains(q)) return false;
          }
          return true;
        }).toList();

        final critical = filtered
            .where(
              (f) => f['severity'] == 'critical' && f['status'] != 'resolved',
            )
            .length;

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('Fraud Reports'),
            actions: [
              IconButton(
                icon: const Icon(Icons.file_download),
                tooltip: 'Export',
                onPressed: _showExportDialog,
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(adminFraudReportsProvider),
              ),
            ],
          ),
          body: Column(
            children: [
              if (critical > 0)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  color: Colors.red.shade50,
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber, color: Colors.red),
                      const SizedBox(width: 8),
                      Text(
                        '$critical critical unresolved reports',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              _buildFilters(theme),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No fraud reports found',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final f = filtered[i];
                          final st = f['status'] as String? ?? 'pending';
                          final sv = f['severity'] as String? ?? 'medium';
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _severityColor(
                                sv,
                              ).withValues(alpha: 0.15),
                              child: Icon(
                                Icons.report,
                                color: _severityColor(sv),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              f['reported_user_id'] as String? ?? 'Unknown',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '${f['report_type'] ?? 'fraud'} · ${f['reason'] ?? ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildSeverityChip(sv),
                                const SizedBox(width: 6),
                                _buildStatusChip(st),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => setState(() => _selectedReport = f),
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
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search reports...',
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
          ],
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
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
                    value: 'investigating',
                    label: Text(
                      'Investigating',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  ButtonSegment(
                    value: 'confirmed',
                    label: Text('Confirmed', style: TextStyle(fontSize: 11)),
                  ),
                  ButtonSegment(
                    value: 'dismissed',
                    label: Text('Dismissed', style: TextStyle(fontSize: 11)),
                  ),
                ],
                selected: {_filter},
                onSelectionChanged: (s) => setState(() => _filter = s.first),
                style: ButtonStyle(visualDensity: VisualDensity.compact),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('Critical', style: TextStyle(fontSize: 10)),
                selected: _severity == 'critical',
                selectedColor: Colors.red.shade100,
                onSelected: (_) => setState(
                  () =>
                      _severity = _severity == 'critical' ? 'all' : 'critical',
                ),
              ),
              const SizedBox(width: 4),
              ChoiceChip(
                label: const Text('High', style: TextStyle(fontSize: 10)),
                selected: _severity == 'high',
                selectedColor: Colors.deepOrange.shade100,
                onSelected: (_) => setState(
                  () => _severity = _severity == 'high' ? 'all' : 'high',
                ),
              ),
              const SizedBox(width: 4),
              ChoiceChip(
                label: const Text('Medium', style: TextStyle(fontSize: 10)),
                selected: _severity == 'medium',
                selectedColor: Colors.orange.shade100,
                onSelected: (_) => setState(
                  () => _severity = _severity == 'medium' ? 'all' : 'medium',
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _buildDetailView(ThemeData theme) {
    final f = _selectedReport!;
    final id = f['id'] as String? ?? '';
    final st = f['status'] as String? ?? 'pending';
    final sv = f['severity'] as String? ?? 'medium';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedReport = null),
        ),
        title: const Text('Fraud Report Detail'),
        actions: [
          if (st != 'confirmed')
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.red),
              tooltip: 'Confirm Fraud',
              onPressed: () => _showConfirmDialog(id),
            ),
          if (st != 'dismissed')
            IconButton(
              icon: const Icon(Icons.close, color: Colors.grey),
              tooltip: 'Dismiss',
              onPressed: () => _showDismissDialog(id),
            ),
          if (st == 'pending')
            IconButton(
              icon: const Icon(Icons.search, color: Colors.orange),
              tooltip: 'Investigate',
              onPressed: () => _changeStatus(id, 'investigating'),
            ),
          if (st == 'confirmed')
            IconButton(
              icon: const Icon(Icons.lock, color: Colors.red),
              tooltip: 'Freeze Account',
              onPressed: () => _showFreezeDialog(id, f),
            ),
          IconButton(
            icon: const Icon(Icons.arrow_upward, color: Colors.deepOrange),
            tooltip: 'Escalate',
            onPressed: () => _showEscalateDialog(id),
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
                color: _severityColor(sv).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _severityColor(sv).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.report, color: _severityColor(sv), size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Severity: ${sv.toUpperCase()}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _severityColor(sv),
                          ),
                        ),
                        Text(
                          'Status: ${st.toUpperCase()}',
                          style: TextStyle(
                            fontSize: 14,
                            color: _statusColor(st),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AdminDetailCard(
              title: 'Report Details',
              items: [
                AdminDetailItem(label: 'Report ID', value: id),
                AdminDetailItem(
                  label: 'Reported User',
                  value: f['reported_user_id']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Reported By',
                  value: f['reported_by']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Report Type',
                  value: f['report_type']?.toString() ?? 'fraud',
                ),
                AdminDetailItem(
                  label: 'Reason',
                  value: f['reason']?.toString() ?? 'N/A',
                  warning: sv == 'critical' || sv == 'high',
                ),
                AdminDetailItem(
                  label: 'Severity',
                  value: sv.toUpperCase(),
                  highlight: sv == 'critical',
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (f['evidence'] != null) ...[
              AdminDetailCard(
                title: 'Evidence',
                items: [
                  AdminDetailItem(
                    label: 'Evidence',
                    value: f['evidence']?.toString() ?? '',
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (f['resolution'] != null) ...[
              AdminDetailCard(
                title: 'Resolution',
                items: [
                  AdminDetailItem(
                    label: 'Resolution',
                    value: f['resolution']?.toString() ?? '',
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            AdminDetailCard(
              title: 'Timeline',
              items: [
                AdminDetailItem(
                  label: 'Reported',
                  value: _fmt(f['created_at']),
                ),
                if (f['reviewed_at'] != null)
                  AdminDetailItem(
                    label: 'Reviewed',
                    value: _fmt(f['reviewed_at']),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: st != 'confirmed'
                        ? () => _showConfirmDialog(id)
                        : null,
                    icon: const Icon(Icons.check_circle, color: Colors.red),
                    label: const Text('Confirm Fraud'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red.shade800,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: st != 'dismissed'
                        ? () => _showDismissDialog(id)
                        : null,
                    icon: const Icon(Icons.close, color: Colors.grey),
                    label: const Text('Dismiss Report'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey.shade100,
                      foregroundColor: Colors.grey.shade700,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showEscalateDialog(id),
                    icon: const Icon(
                      Icons.arrow_upward,
                      color: Colors.deepOrange,
                    ),
                    label: const Text('Escalate Case'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.deepOrange.shade50,
                      foregroundColor: Colors.deepOrange.shade800,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: st == 'confirmed'
                        ? () => _showFreezeDialog(id, f)
                        : null,
                    icon: const Icon(Icons.lock, color: Colors.red),
                    label: const Text('Freeze Account'),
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

  Future<void> _changeStatus(String id, String status) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.resolveFraudReport(id, status, 'Status updated by admin');
    await _audit(repo, 'fraud_$status', id);
    ref.invalidate(adminFraudReportsProvider);
    setState(() => _selectedReport = null);
  }

  void _showConfirmDialog(String id) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Confirm Fraud',
        icon: Icons.report,
        iconColor: Colors.red,
        confirmLabel: 'Confirm Fraud',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.resolveFraudReport(id, 'confirmed', ctrl.text);
          await _audit(repo, 'confirm_fraud', id);
          ref.invalidate(adminFraudReportsProvider);
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedReport = null);
        },
        children: [
          const Text(
            'Mark this report as confirmed fraud. Immediate action may be required.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Action Taken',
              hintText: 'Account frozen, case escalated',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showDismissDialog(String id) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Dismiss Report',
        icon: Icons.close,
        iconColor: Colors.grey,
        confirmLabel: 'Dismiss',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.resolveFraudReport(id, 'dismissed', ctrl.text);
          await _audit(repo, 'dismiss_fraud', id);
          ref.invalidate(adminFraudReportsProvider);
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedReport = null);
        },
        children: [
          const Text('Dismiss this fraud report as unfounded.'),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Reason',
              hintText: 'No evidence found',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showEscalateDialog(String id) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Escalate Case',
        icon: Icons.arrow_upward,
        iconColor: Colors.deepOrange,
        confirmLabel: 'Escalate',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.resolveFraudReport(id, 'escalated', ctrl.text);
          await _audit(repo, 'escalate_fraud', id);
          ref.invalidate(adminFraudReportsProvider);
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedReport = null);
        },
        children: [
          const Text('Escalate this case to senior management.'),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Escalation Notes',
              hintText: 'Requires legal review',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showFreezeDialog(String id, Map<String, dynamic> f) {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Freeze Account',
        icon: Icons.lock,
        iconColor: Colors.red,
        confirmLabel: 'Freeze Account',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.suspendUser(
            f['reported_user_id'] as String? ?? '',
            'Fraud confirmed - account frozen',
          );
          await _audit(repo, 'freeze_account_fraud', id);
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Account ${f['reported_user_id']} frozen'),
              ),
            );
          }
        },
        children: [
          Text('Freeze account for user: ${f['reported_user_id'] ?? 'N/A'}'),
        ],
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Export Fraud Reports',
        icon: Icons.file_download,
        iconColor: Colors.blue,
        confirmLabel: 'Export',
        onConfirm: () async {
          if (ctx.mounted) Navigator.pop(ctx);
        },
        children: [
          const Text('Export fraud reports as CSV or PDF.'),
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

  Future<void> _audit(AdminRepository r, String a, String id) async {
    try {
      await r.sendAdminNotification(
        userId: null,
        title: 'AUDIT: $a',
        body: 'Entity: $id',
        type: 'audit',
        category: 'fraud',
      );
    } catch (_) {}
  }

  Color _severityColor(String s) => switch (s) {
    'critical' => Colors.red,
    'high' => Colors.deepOrange,
    'medium' => Colors.orange,
    _ => Colors.grey,
  };
  Color _statusColor(String s) => switch (s) {
    'confirmed' => Colors.red,
    'dismissed' => Colors.grey,
    'investigating' => Colors.orange,
    _ => Colors.blueGrey,
  };
  Widget _buildSeverityChip(String s) {
    final c = _severityColor(s);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        s.toUpperCase(),
        style: TextStyle(color: c, fontSize: 9, fontWeight: FontWeight.w600),
      ),
    );
  }

  Widget _buildStatusChip(String s) {
    final (l, c) = switch (s) {
      'confirmed' => ('Confirmed', Colors.red),
      'dismissed' => ('Dismissed', Colors.grey),
      'investigating' => ('Investigating', Colors.orange),
      _ => ('Pending', Colors.blueGrey),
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

  Widget _errorView(e) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.error_outline, size: 48),
        Text('Error: $e'),
        ElevatedButton(
          onPressed: () => ref.invalidate(adminFraudReportsProvider),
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
