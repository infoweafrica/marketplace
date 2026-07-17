import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Drivers list + detail + actions screen
class AdminDriversScreen extends ConsumerStatefulWidget {
  const AdminDriversScreen({super.key});
  @override
  ConsumerState<AdminDriversScreen> createState() => _AdminDriversScreenState();
}

class _AdminDriversScreenState extends ConsumerState<AdminDriversScreen> {
  String _filter = 'all';
  String _search = '';
  Map<String, dynamic>? _selectedDriver;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedDriver != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final driversAsync = ref.watch(adminDriversProvider(null));
    return driversAsync.when(
      data: (items) {
        var filtered = items.where((d) {
          final ia = d['is_active'] as bool? ?? false;
          if (_filter == 'active' && !ia) return false;
          if (_filter == 'inactive' && ia) return false;
          if (_search.isNotEmpty) {
            final name =
                (d['name'] as String? ?? d['phone_number'] as String? ?? '')
                    .toLowerCase();
            if (!name.contains(_search.toLowerCase())) return false;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('Driver Management'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(adminDriversProvider(null)),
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
                          'No drivers found',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final d = filtered[i];
                          final ia = d['is_active'] as bool? ?? false;
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: (ia ? Colors.green : Colors.grey)
                                  .withValues(alpha: 0.15),
                              child: Icon(
                                Icons.local_shipping,
                                color: ia ? Colors.green : Colors.grey,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              d['name'] as String? ?? 'Unknown',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: ia
                                    ? null
                                    : TextDecoration.lineThrough,
                              ),
                            ),
                            subtitle: Text(
                              '${d['vehicle_type'] ?? ''} · ${d['phone_number'] ?? ''} · ⭐ ${((d['rating'] as num?)?.toDouble() ?? 5).toStringAsFixed(1)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildChip(
                                  ia ? 'Active' : 'Inactive',
                                  ia ? Colors.green : Colors.grey,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${d['successful_deliveries'] ?? 0}/${d['total_deliveries'] ?? 0}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => setState(() => _selectedDriver = d),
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
              hintText: 'Search drivers...',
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
              value: 'inactive',
              label: Text('Inactive', style: TextStyle(fontSize: 11)),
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
    final d = _selectedDriver!;
    final id = d['id'] as String? ?? '';
    final ia = d['is_active'] as bool? ?? false;
    final rating = (d['rating'] as num?)?.toDouble() ?? 5.0;
    final success = d['successful_deliveries'] as int? ?? 0;
    final total = d['total_deliveries'] as int? ?? 0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedDriver = null),
        ),
        title: Text(d['name'] as String? ?? 'Driver Detail'),
        actions: [
          IconButton(
            icon: Icon(
              ia ? Icons.block : Icons.check_circle,
              color: ia ? Colors.red : Colors.green,
            ),
            tooltip: ia ? 'Deactivate' : 'Activate',
            onPressed: () => _toggleActive(id, ia),
          ),
          IconButton(
            icon: const Icon(Icons.assignment, color: Colors.blue),
            tooltip: 'View Documents',
            onPressed: () => {},
          ),
          IconButton(
            icon: const Icon(Icons.analytics, color: Colors.blue),
            tooltip: 'Performance',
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
                color: (ia ? Colors.green : Colors.red).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: (ia ? Colors.green : Colors.red).withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: (ia ? Colors.green : Colors.red)
                        .withValues(alpha: 0.2),
                    child: Icon(
                      Icons.local_shipping,
                      color: ia ? Colors.green : Colors.red,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ia ? 'ACTIVE DRIVER' : 'INACTIVE',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: ia ? Colors.green : Colors.red,
                          ),
                        ),
                        Text(
                          '⭐ ${rating.toStringAsFixed(1)} · ${d['vehicle_type'] ?? 'N/A'}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            AdminDetailCard(
              title: 'Personal Details',
              items: [
                AdminDetailItem(
                  label: 'Name',
                  value: d['name']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Phone',
                  value: d['phone_number']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Email',
                  value: d['email']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Vehicle Type',
                  value: d['vehicle_type']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'License Plate',
                  value: d['license_plate']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'License Number',
                  value: d['license_number']?.toString() ?? 'N/A',
                ),
              ],
            ),
            const SizedBox(height: 12),
            AdminDetailCard(
              title: 'Performance',
              items: [
                AdminDetailItem(
                  label: 'Rating',
                  value: '⭐ ${rating.toStringAsFixed(1)}',
                  highlight: rating >= 4.5,
                ),
                AdminDetailItem(
                  label: 'Successful Deliveries',
                  value: '$success / $total',
                  highlight: total > 0 && success / total > 0.9,
                ),
                AdminDetailItem(label: 'Total Deliveries', value: '$total'),
              ],
            ),
            const SizedBox(height: 12),
            AdminDetailCard(
              title: 'Documents',
              items: [
                AdminDetailItem(
                  label: 'License Status',
                  value: d['license_verified'] == true ? 'Verified' : 'Pending',
                  highlight: d['license_verified'] == true,
                  warning: d['license_verified'] != true,
                ),
                AdminDetailItem(
                  label: 'Documents',
                  value: d['documents_url'] != null
                      ? 'Uploaded'
                      : 'Not Uploaded',
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _toggleActive(id, ia),
                    icon: Icon(
                      ia ? Icons.block : Icons.check_circle,
                      color: ia ? Colors.red : Colors.green,
                    ),
                    label: Text(ia ? 'Deactivate Driver' : 'Activate Driver'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: (ia ? Colors.red : Colors.green).shade50,
                      foregroundColor:
                          (ia ? Colors.red : Colors.green).shade800,
                      padding: const EdgeInsets.all(16),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showAssignDeliveryDialog(id),
                    icon: const Icon(Icons.assignment, color: Colors.blue),
                    label: const Text('Assign Delivery'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue.shade50,
                      foregroundColor: Colors.blue.shade800,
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

  Future<void> _toggleActive(String id, bool currentlyActive) async {
    final repo = ref.read(adminRepositoryProvider);
    if (currentlyActive) {
      await repo.deactivateDriver(id);
    } else {
      await repo.activateDriver(id);
    }
    await _audit(
      repo,
      currentlyActive ? 'deactivate_driver' : 'activate_driver',
      id,
    );
    ref.invalidate(adminDriversProvider(null));
    setState(() => _selectedDriver = null);
  }

  void _showAssignDeliveryDialog(String driverId) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Assign Delivery',
        icon: Icons.assignment,
        iconColor: Colors.blue,
        confirmLabel: 'Assign',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await _audit(repo, 'assign_delivery', '$driverId -> ${ctrl.text}');
          if (ctx.mounted) Navigator.pop(ctx);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Delivery assigned to driver $driverId')),
            );
          }
        },
        children: [
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Order ID',
              hintText: 'order-01',
              border: OutlineInputBorder(),
            ),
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
        category: 'driver',
      );
    } catch (_) {}
  }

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
  Widget _errorView(e) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.error_outline, size: 48),
        Text('Error: $e'),
        ElevatedButton(
          onPressed: () => ref.invalidate(adminDriversProvider(null)),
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
