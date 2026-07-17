import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Orders list + detail + actions screen
class AdminOrdersScreen extends ConsumerStatefulWidget {
  const AdminOrdersScreen({super.key});
  @override
  ConsumerState<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends ConsumerState<AdminOrdersScreen> {
  String _filter =
      'all'; // all, pending, confirmed, processing, shipped, delivered, cancelled, disputed
  String _search = '';
  Map<String, dynamic>? _selectedOrder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedOrder != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final async = ref.watch(adminOrdersProvider(null));
    return async.when(
      data: (items) {
        var filtered = items.where((o) {
          final st = o['status'] as String? ?? 'pending';
          if (_filter != 'all' && st != _filter) return false;
          if (_search.isNotEmpty) {
            final oid = (o['id'] as String? ?? '').toLowerCase();
            final buyer =
                (o['buyer_name'] as String? ??
                        o['phone_number'] as String? ??
                        '')
                    .toLowerCase();
            final q = _search.toLowerCase();
            if (!oid.contains(q) && !buyer.contains(q)) return false;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('Orders Management'),
            actions: [
              IconButton(
                icon: const Icon(Icons.file_download),
                tooltip: 'Export',
                onPressed: _showExportDialog,
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(adminOrdersProvider(null)),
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
                          'No orders found',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final o = filtered[i];
                          final st = o['status'] as String? ?? 'pending';
                          final oid = (o['id'] as String? ?? '');
                          final cur = o['currency'] as String? ?? 'KES';
                          final amt =
                              (o['total_amount'] as num?)?.toDouble() ?? 0;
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
                              '#${oid.length > 8 ? oid.substring(0, 8) : oid}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontFamily: 'monospace',
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${o['buyer_name'] ?? o['phone_number'] ?? 'N/A'} · ${o['items_count'] ?? 0} items',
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
                            onTap: () => setState(() => _selectedOrder = o),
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
              onPressed: () => ref.invalidate(adminOrdersProvider(null)),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(ThemeData theme) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            decoration: InputDecoration(
              hintText: 'Search by order ID or buyer...',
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
              value: 'processing',
              label: Text('Processing', style: TextStyle(fontSize: 11)),
            ),
            ButtonSegment(
              value: 'shipped',
              label: Text('Shipped', style: TextStyle(fontSize: 11)),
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
    final o = _selectedOrder!;
    final id = o['id'] as String? ?? '';
    final st = o['status'] as String? ?? 'pending';
    final cur = o['currency'] as String? ?? 'KES';
    final amt = (o['total_amount'] as num?)?.toDouble() ?? 0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedOrder = null),
        ),
        title: Text('Order #${id.length > 8 ? id.substring(0, 8) : id}'),
        actions: _buildOrderActions(id, st),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Banner with Action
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
                  Expanded(
                    child: Column(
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
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (st == 'pending') const SizedBox(height: 8),
                        if (st == 'pending')
                          Wrap(
                            spacing: 8,
                            children: [
                              ActionChip(
                                avatar: const Icon(
                                  Icons.check,
                                  size: 16,
                                  color: Colors.blue,
                                ),
                                label: const Text('Confirm'),
                                onPressed: () => _changeStatus(id, 'confirmed'),
                              ),
                              ActionChip(
                                avatar: const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Colors.red,
                                ),
                                label: const Text('Cancel'),
                                onPressed: () => _showCancelDialog(id),
                              ),
                            ],
                          ),
                        if (st == 'confirmed')
                          ActionChip(
                            avatar: const Icon(
                              Icons.autorenew,
                              size: 16,
                              color: Colors.purple,
                            ),
                            label: const Text('Start Processing'),
                            onPressed: () => _changeStatus(id, 'processing'),
                          ),
                        if (st == 'processing')
                          ActionChip(
                            avatar: const Icon(
                              Icons.local_shipping,
                              size: 16,
                              color: Colors.teal,
                            ),
                            label: const Text('Mark Shipped'),
                            onPressed: () => _showShipDialog(id),
                          ),
                        if (st == 'shipped')
                          ActionChip(
                            avatar: const Icon(
                              Icons.check_circle,
                              size: 16,
                              color: Colors.green,
                            ),
                            label: const Text('Mark Delivered'),
                            onPressed: () => _changeStatus(id, 'delivered'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Order Details
            AdminDetailCard(
              title: 'Order Information',
              items: [
                AdminDetailItem(label: 'Order ID', value: id),
                AdminDetailItem(
                  label: 'Buyer',
                  value:
                      o['buyer_name']?.toString() ??
                      o['phone_number']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Seller',
                  value:
                      o['seller_name']?.toString() ??
                      o['seller_id']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Total Amount',
                  value: '$cur ${amt.toStringAsFixed(2)}',
                  highlight: true,
                ),
                AdminDetailItem(
                  label: 'Items Count',
                  value: '${o['items_count'] ?? 0}',
                ),
                AdminDetailItem(
                  label: 'Delivery Address',
                  value: o['delivery_address']?.toString() ?? 'N/A',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Delivery Info
            AdminDetailCard(
              title: 'Delivery',
              items: [
                AdminDetailItem(
                  label: 'Driver',
                  value:
                      o['driver_name']?.toString() ??
                      o['driver_id']?.toString() ??
                      'Not Assigned',
                ),
                AdminDetailItem(
                  label: 'Tracking Number',
                  value: o['tracking_number']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Estimated Delivery',
                  value: o['estimated_delivery']?.toString() ?? 'N/A',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Payment Info
            AdminDetailCard(
              title: 'Payment',
              items: [
                AdminDetailItem(
                  label: 'Payment Status',
                  value: o['payment_status']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Payment Method',
                  value: o['payment_method']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Transaction ID',
                  value: o['transaction_id']?.toString() ?? 'N/A',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Timeline
            AdminDetailCard(
              title: 'Timeline',
              items: [
                AdminDetailItem(label: 'Created', value: _fmt(o['created_at'])),
                if (o['confirmed_at'] != null)
                  AdminDetailItem(
                    label: 'Confirmed',
                    value: _fmt(o['confirmed_at']),
                  ),
                if (o['shipped_at'] != null)
                  AdminDetailItem(
                    label: 'Shipped',
                    value: _fmt(o['shipped_at']),
                  ),
                if (o['delivered_at'] != null)
                  AdminDetailItem(
                    label: 'Delivered',
                    value: _fmt(o['delivered_at']),
                  ),
              ],
            ),
            const SizedBox(height: 24),

            // Bottom Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: st == 'pending' || st == 'confirmed'
                        ? () => _showCancelDialog(id)
                        : null,
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    label: const Text('Cancel Order'),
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
                    onPressed: st == 'pending'
                        ? () => _showRefundDialog(id)
                        : null,
                    icon: const Icon(Icons.undo, color: Colors.orange),
                    label: const Text('Refund Order'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange.shade50,
                      foregroundColor: Colors.orange.shade800,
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
                    onPressed: () => _showAssignDriverDialog(id),
                    icon: const Icon(Icons.person_add, color: Colors.blue),
                    label: const Text('Assign Driver'),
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
                    onPressed: () => _showContactUserDialog(id, o),
                    icon: const Icon(Icons.message, color: Colors.blue),
                    label: const Text('Contact Buyer'),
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

  List<Widget> _buildOrderActions(String id, String st) {
    final actions = <Widget>[
      PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert),
        onSelected: (act) async {
          switch (act) {
            case 'confirmed':
              _changeStatus(id, 'confirmed');
              break;
            case 'processing':
              _changeStatus(id, 'processing');
              break;
            case 'shipped':
              _showShipDialog(id);
              break;
            case 'delivered':
              _changeStatus(id, 'delivered');
              break;
            case 'cancelled':
              _showCancelDialog(id);
              break;
            case 'contact_seller':
              _showContactSellerDialog(id, _selectedOrder!);
              break;
          }
        },
        itemBuilder: (_) => [
          if (st == 'pending')
            const PopupMenuItem(
              value: 'confirmed',
              child: ListTile(
                leading: Icon(Icons.check_circle, color: Colors.blue),
                title: Text('Confirm'),
                dense: true,
              ),
            ),
          if (st == 'confirmed' || st == 'pending')
            const PopupMenuItem(
              value: 'processing',
              child: ListTile(
                leading: Icon(Icons.autorenew, color: Colors.purple),
                title: Text('Processing'),
                dense: true,
              ),
            ),
          if (st == 'processing')
            const PopupMenuItem(
              value: 'shipped',
              child: ListTile(
                leading: Icon(Icons.local_shipping, color: Colors.teal),
                title: Text('Shipped'),
                dense: true,
              ),
            ),
          if (st == 'shipped')
            const PopupMenuItem(
              value: 'delivered',
              child: ListTile(
                leading: Icon(Icons.check, color: Colors.green),
                title: Text('Delivered'),
                dense: true,
              ),
            ),
          if (st != 'cancelled' && st != 'delivered')
            const PopupMenuItem(
              value: 'cancelled',
              child: ListTile(
                leading: Icon(Icons.cancel, color: Colors.red),
                title: Text('Cancel'),
                dense: true,
              ),
            ),
          const PopupMenuItem(
            value: 'contact_seller',
            child: ListTile(
              leading: Icon(Icons.store, color: Colors.blue),
              title: Text('Contact Seller'),
              dense: true,
            ),
          ),
        ],
      ),
    ];
    return actions;
  }

  // ─── Actions ───
  Future<void> _changeStatus(String id, String status) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.resolveDispute(id, status);
    await _recordAudit(repo, 'change_order_status', id, 'Status: $status');
    ref.invalidate(adminOrdersProvider(null));
    setState(() => _selectedOrder = null);
  }

  void _showCancelDialog(String id) {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Cancel Order',
        icon: Icons.cancel,
        iconColor: Colors.red,
        confirmLabel: 'Cancel Order',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.resolveDispute(id, 'cancelled');
          await _recordAudit(repo, 'cancel_order', id, reasonCtrl.text);
          ref.invalidate(adminOrdersProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedOrder = null);
        },
        children: [
          const Text(
            'Cancel this order and notify the buyer. A refund may need to be processed separately.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: reasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Cancellation Reason',
              hintText: 'Customer request',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showShipDialog(String id) {
    final trackingCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Mark as Shipped',
        icon: Icons.local_shipping,
        iconColor: Colors.teal,
        confirmLabel: 'Mark Shipped',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.resolveDispute(id, 'shipped');
          await _recordAudit(
            repo,
            'mark_shipped',
            id,
            'Tracking: ${trackingCtrl.text}',
          );
          ref.invalidate(adminOrdersProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedOrder = null);
        },
        children: [
          TextField(
            controller: trackingCtrl,
            decoration: const InputDecoration(
              labelText: 'Tracking Number',
              hintText: 'TNG-12345',
              border: OutlineInputBorder(),
            ),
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
        title: 'Refund Order',
        icon: Icons.undo,
        iconColor: Colors.orange,
        confirmLabel: 'Refund',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.resolveDispute(id, 'refunded');
          await _recordAudit(repo, 'refund_order', id, reasonCtrl.text);
          ref.invalidate(adminOrdersProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedOrder = null);
        },
        children: [
          const Text('Process a full refund for this order.'),
          const SizedBox(height: 12),
          TextField(
            controller: reasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Refund Reason',
              hintText: 'Order cancelled by admin',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  void _showAssignDriverDialog(String id) {
    final driverCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Assign Driver',
        icon: Icons.person_add,
        iconColor: Colors.blue,
        confirmLabel: 'Assign',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await _recordAudit(
            repo,
            'assign_driver',
            id,
            'Driver: ${driverCtrl.text}',
          );
          ref.invalidate(adminOrdersProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Driver ${driverCtrl.text} assigned to order'),
              ),
            );
          }
        },
        children: [
          TextField(
            controller: driverCtrl,
            decoration: const InputDecoration(
              labelText: 'Driver ID',
              hintText: 'driver-01',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }

  void _showContactUserDialog(String id, Map<String, dynamic> o) {
    final msgCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Contact Buyer',
        icon: Icons.message,
        iconColor: Colors.blue,
        confirmLabel: 'Send',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.sendAdminNotification(
            userId: o['buyer_id'] as String?,
            title: 'Order Update',
            body: msgCtrl.text,
            type: 'info',
            category: 'order',
          );
          if (ctx.mounted) Navigator.pop(ctx);
        },
        children: [
          Text(
            'Send message to ${o['buyer_name'] ?? o['phone_number'] ?? 'buyer'}',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: msgCtrl,
            decoration: const InputDecoration(
              labelText: 'Message',
              hintText: 'Your order is being processed',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  void _showContactSellerDialog(String id, Map<String, dynamic> o) {
    final msgCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Contact Seller',
        icon: Icons.store,
        iconColor: Colors.blue,
        confirmLabel: 'Send',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.sendAdminNotification(
            userId: o['seller_id'] as String?,
            title: 'Order Update',
            body: msgCtrl.text,
            type: 'info',
            category: 'order',
          );
          if (ctx.mounted) Navigator.pop(ctx);
        },
        children: [
          Text('Send message to ${o['seller_name'] ?? 'seller'}'),
          const SizedBox(height: 12),
          TextField(
            controller: msgCtrl,
            decoration: const InputDecoration(
              labelText: 'Message',
              hintText: 'New order requires attention',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Export Orders',
        icon: Icons.file_download,
        iconColor: Colors.blue,
        confirmLabel: 'Export CSV',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await _recordAudit(repo, 'export_orders', 'all', 'CSV');
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Export started.')));
          }
        },
        children: [
          const Text('Export order data as CSV.'),
          DropdownButtonFormField<String>(
                    isExpanded: true,
            initialValue: 'MW',
            decoration: const InputDecoration(
              labelText: 'Date Range',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'MW', child: Text('All Time')),
              DropdownMenuItem(value: 'today', child: Text('Today')),
              DropdownMenuItem(value: '7days', child: Text('Last 7 Days')),
              DropdownMenuItem(value: '30days', child: Text('Last 30 Days')),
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
        category: 'order',
      );
    } catch (_) {}
  }

  // ─── Helpers ───
  Color _statusColor(String st) => switch (st) {
    'confirmed' => Colors.blue,
    'processing' => Colors.purple,
    'shipped' => Colors.teal,
    'delivered' => Colors.green,
    'cancelled' => Colors.red,
    'refunded' => Colors.orange,
    'disputed' => Colors.red.shade900,
    _ => Colors.orange,
  };

  IconData _statusIcon(String st) => switch (st) {
    'confirmed' => Icons.check_circle_outline,
    'processing' => Icons.autorenew,
    'shipped' => Icons.local_shipping,
    'delivered' => Icons.check_circle,
    'cancelled' => Icons.cancel,
    'refunded' => Icons.undo,
    'disputed' => Icons.gpp_bad,
    _ => Icons.pending,
  };

  Widget _buildStatusChip(String st) {
    final (label, color) = switch (st) {
      'confirmed' => ('Confirmed', Colors.blue),
      'processing' => ('Processing', Colors.purple),
      'shipped' => ('Shipped', Colors.teal),
      'delivered' => ('Delivered', Colors.green),
      'cancelled' => ('Cancelled', Colors.red),
      'refunded' => ('Refunded', Colors.orange),
      'disputed' => ('Disputed', Colors.red.shade900),
      _ => ('Pending', Colors.orange),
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
