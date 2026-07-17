import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Moderation list + detail + actions screen
class AdminModerationScreen extends ConsumerStatefulWidget {
  const AdminModerationScreen({super.key});
  @override
  ConsumerState<AdminModerationScreen> createState() =>
      _AdminModerationScreenState();
}

class _AdminModerationScreenState extends ConsumerState<AdminModerationScreen> {
  String _filter = 'all'; // all, pending, approved, rejected, shadowbanned
  String _search = '';
  Map<String, dynamic>? _selectedItem;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedItem != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final async = ref.watch(adminModQueueProvider(null));
    return async.when(
      data: (items) {
        var filtered = items.where((m) {
          final st = m['status'] as String? ?? 'pending';
          if (_filter != 'all' && st != _filter) return false;
          if (_search.isNotEmpty) {
            final tid = (m['target_id'] as String? ?? '').toLowerCase();
            final tt = (m['target_type'] as String? ?? '').toLowerCase();
            final q = _search.toLowerCase();
            if (!tid.contains(q) && !tt.contains(q)) return false;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('Moderation Queue'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(adminModQueueProvider(null)),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildFilters(theme),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No moderation items',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final m = filtered[i];
                          final st = m['status'] as String? ?? 'pending';
                          final tt = m['target_type'] as String? ?? '';
                          final tid = m['target_id'] as String? ?? '';
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: _typeColor(tt).withValues(alpha: 0.15),
                              child: Icon(
                                _typeIcon(tt),
                                color: _typeColor(tt),
                                size: 20,
                              ),
                            ),
                            title: Text(
                              tt.replaceAll('_', ' ').toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              '#${tid.length > 8 ? tid.substring(0, 8) : tid} · ${m['reason'] ?? ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildStatusChip(st),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => setState(() => _selectedItem = m),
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
    child: Row(
      children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search by target ID or type...',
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
              value: 'approved',
              label: Text('Approved', style: TextStyle(fontSize: 11)),
            ),
            ButtonSegment(
              value: 'rejected',
              label: Text('Rejected', style: TextStyle(fontSize: 11)),
            ),
          ],
          selected: {_filter},
          onSelectionChanged: (s) => setState(() => _filter = s.first),
          style: ButtonStyle(visualDensity: VisualDensity.compact),
        ),
      ],
    ),
  );

  Widget _buildDetailView(ThemeData theme) {
    final m = _selectedItem!;
    final id = m['id'] as String? ?? '';
    final st = m['status'] as String? ?? 'pending';
    final tt = m['target_type'] as String? ?? '';
    final tid = m['target_id'] as String? ?? '';
    final Color shade900 = const Color(0xFFB71C1C);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedItem = null),
        ),
        title: const Text('Moderation Detail'),
        actions: [
          if (st == 'pending')
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              tooltip: 'Approve',
              onPressed: () => _showApproveDialog(id),
            ),
          if (st == 'pending')
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.red),
              tooltip: 'Reject',
              onPressed: () => _showRejectDialog(id),
            ),
          if (st == 'pending')
            IconButton(
              icon: Icon(Icons.visibility_off, color: shade900),
              tooltip: 'Shadowban',
              onPressed: () => _showShadowbanDialog(id, tid, tt),
            ),
          IconButton(
            icon: const Icon(Icons.warning, color: Colors.orange),
            tooltip: 'Warn User',
            onPressed: () => _showWarnDialog(tid),
          ),
          IconButton(
            icon: const Icon(Icons.block, color: Colors.red),
            tooltip: 'Ban User',
            onPressed: () => _showBanDialog(tid),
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
                color: _statusC(st).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _statusC(st).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(_typeIcon(tt), color: _typeColor(tt), size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tt.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _typeColor(tt),
                          ),
                        ),
                        Text(
                          'Status: ${st.toUpperCase()}',
                          style: TextStyle(fontSize: 14, color: _statusC(st)),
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
                AdminDetailItem(label: 'Moderation ID', value: id),
                AdminDetailItem(
                  label: 'Target Type',
                  value: tt.replaceAll('_', ' '),
                ),
                AdminDetailItem(
                  label: 'Target ID',
                  value: tid,
                  highlight: true,
                ),
                AdminDetailItem(
                  label: 'Reason',
                  value: m['reason']?.toString() ?? 'N/A',
                  warning: true,
                ),
                AdminDetailItem(
                  label: 'Reported By',
                  value: m['reported_by']?.toString() ?? 'System',
                ),
                AdminDetailItem(
                  label: 'Moderator Notes',
                  value: m['moderator_notes']?.toString() ?? '-',
                ),
              ],
            ),
            const SizedBox(height: 12),
            AdminDetailCard(
              title: 'Timeline',
              items: [
                AdminDetailItem(label: 'Created', value: _fmt(m['created_at'])),
                if (m['resolved_at'] != null)
                  AdminDetailItem(
                    label: 'Resolved',
                    value: _fmt(m['resolved_at']),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            if (st == 'pending') ...[
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _actionBtn(
                    'Approve',
                    Icons.check_circle,
                    Colors.green,
                    () => _showApproveDialog(id),
                  ),
                  _actionBtn(
                    'Reject',
                    Icons.cancel,
                    Colors.red,
                    () => _showRejectDialog(id),
                  ),
                  _actionBtn(
                    'Shadowban',
                    Icons.visibility_off,
                    shade900,
                    () => _showShadowbanDialog(id, tid, tt),
                  ),
                  _actionBtn(
                    'Remove Content',
                    Icons.delete,
                    Colors.deepOrange,
                    () => _showRemoveContentDialog(id, tid, tt),
                  ),
                  _actionBtn(
                    'Warn User',
                    Icons.warning,
                    Colors.orange,
                    () => _showWarnDialog(tid),
                  ),
                  _actionBtn(
                    'Ban User',
                    Icons.block,
                    Colors.red,
                    () => _showBanDialog(tid),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _actionBtn(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) => SizedBox(
    width: MediaQuery.of(context).size.width * 0.42,
    child: ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18, color: color),
      label: Text(label, style: TextStyle(fontSize: 12, color: color)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color.withValues(alpha: 0.1),
        padding: const EdgeInsets.all(12),
      ),
    ),
  );

  void _showApproveDialog(String id) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Approve Content',
        icon: Icons.check_circle,
        iconColor: Colors.green,
        confirmLabel: 'Approve',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.approveModeration(id, ctrl.text);
          await _audit(repo, 'approve_moderation', id);
          ref.invalidate(adminModQueueProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedItem = null);
        },
        children: [
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Notes',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(String id) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Reject Content',
        icon: Icons.cancel,
        iconColor: Colors.red,
        confirmLabel: 'Reject',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.rejectModeration(id, ctrl.text);
          await _audit(repo, 'reject_moderation', id);
          ref.invalidate(adminModQueueProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedItem = null);
        },
        children: [
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Reason',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  void _showShadowbanDialog(String id, String targetId, String targetType) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Shadowban Item',
        icon: Icons.visibility_off,
        iconColor: const Color(0xFFB71C1C),
        confirmLabel: 'Shadowban',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.shadowbanItem(targetType, targetId, ctrl.text);
          await _audit(repo, 'shadowban', id);
          ref.invalidate(adminModQueueProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedItem = null);
        },
        children: [
          Text('Shadowban $targetType #$targetId'),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Reason',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  void _showRemoveContentDialog(String id, String targetId, String targetType) {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Remove Content',
        icon: Icons.delete,
        iconColor: Colors.deepOrange,
        confirmLabel: 'Remove',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.shadowbanItem(targetType, targetId, 'Removed by admin');
          await _audit(repo, 'remove_content', id);
          ref.invalidate(adminModQueueProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedItem = null);
        },
        children: [Text('Remove $targetType #$targetId permanently?')],
      ),
    );
  }

  void _showWarnDialog(String userId) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Warn User',
        icon: Icons.warning,
        iconColor: Colors.orange,
        confirmLabel: 'Send Warning',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.sendAdminNotification(
            userId: userId,
            title: '⚠️ Content Warning',
            body: ctrl.text,
            type: 'warning',
            category: 'moderation',
          );
          await _audit(repo, 'warn_user', userId);
          if (ctx.mounted) Navigator.pop(ctx);
        },
        children: [
          const Text('Send a warning to the user.'),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Warning Message',
              hintText: 'Your post violated our terms',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  void _showBanDialog(String userId) {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Ban User',
        icon: Icons.block,
        iconColor: Colors.red,
        confirmLabel: 'Ban User',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.suspendUser(userId, 'Banned for content violation');
          await _audit(repo, 'ban_user', userId);
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('User $userId banned')));
          }
        },
        children: [const Text('Ban this user from the platform?')],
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
        category: 'moderation',
      );
    } catch (_) {}
  }

  Color _statusC(String s) => switch (s) {
    'approved' => Colors.green,
    'rejected' => Colors.red,
    'shadowbanned' => const Color(0xFFB71C1C),
    _ => Colors.orange,
  };
  Color _typeColor(String t) => switch (t) {
    'product' => Colors.blue,
    'user' => Colors.purple,
    'post' => Colors.teal,
    'message' => Colors.indigo,
    _ => Colors.grey,
  };
  IconData _typeIcon(String t) => switch (t) {
    'product' => Icons.inventory,
    'user' => Icons.person,
    'post' => Icons.article,
    'message' => Icons.message,
    _ => Icons.shield,
  };
  Widget _buildStatusChip(String s) {
    final (l, c) = switch (s) {
      'approved' => ('Approved', Colors.green),
      'rejected' => ('Rejected', Colors.red),
      'shadowbanned' => ('Banned', const Color(0xFFB71C1C)),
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

  Widget _errorView(e) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.error_outline, size: 48),
        Text('Error: $e'),
        ElevatedButton(
          onPressed: () => ref.invalidate(adminModQueueProvider(null)),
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
