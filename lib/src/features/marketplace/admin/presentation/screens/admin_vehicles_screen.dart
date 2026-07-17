import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Vehicles control center: list → full detail with documents → actions
class AdminVehiclesScreen extends ConsumerStatefulWidget {
  const AdminVehiclesScreen({super.key});
  @override
  ConsumerState<AdminVehiclesScreen> createState() =>
      _AdminVehiclesScreenState();
}

class _AdminVehiclesScreenState extends ConsumerState<AdminVehiclesScreen> {
  String _filter = 'all';
  String _search = '';
  Map<String, dynamic>? _selectedVehicle;

  @override
  Widget build(BuildContext context) {
    if (_selectedVehicle != null) return _buildDetailView();
    return _buildListView();
  }

  Widget _buildListView() {
    final async = ref.watch(adminVehiclesProvider(null));
    return async.when(
      data: (items) {
        var filtered = items.where((v) {
          final ms = v['moderation_status'] as String? ?? 'pending';
          final sold = v['is_sold'] == true;
          if (_filter == 'pending' && ms != 'pending') return false;
          if (_filter == 'approved' && ms != 'approved') return false;
          if (_filter == 'sold' && !sold) return false;
          if (_search.isNotEmpty) {
            final txt =
                '${v['make'] ?? ''} ${v['model'] ?? ''} ${v['seller_name'] ?? ''}'
                    .toLowerCase();
            if (!txt.contains(_search.toLowerCase())) return false;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('Vehicle Management'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(adminVehiclesProvider(null)),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: InputDecoration(
                          hintText: 'Search vehicles...',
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
                          label: Text(
                            'Pending',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        ButtonSegment(
                          value: 'approved',
                          label: Text(
                            'Approved',
                            style: TextStyle(fontSize: 11),
                          ),
                        ),
                        ButtonSegment(
                          value: 'sold',
                          label: Text('Sold', style: TextStyle(fontSize: 11)),
                        ),
                      ],
                      selected: {_filter},
                      onSelectionChanged: (s) =>
                          setState(() => _filter = s.first),
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('No vehicles found'))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final v = filtered[i];
                          final sold = v['is_sold'] == true;
                          final ms =
                              v['moderation_status'] as String? ?? 'pending';
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  (sold
                                          ? Colors.grey
                                          : ms == 'approved'
                                          ? Colors.green
                                          : Colors.orange)
                                      .withValues(alpha: 0.15),
                              child: Icon(
                                Icons.directions_car,
                                color: sold
                                    ? Colors.grey
                                    : ms == 'approved'
                                    ? Colors.green
                                    : Colors.orange,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              '${v['make'] ?? ''} ${v['model'] ?? ''}',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: sold
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            subtitle: Text(
                              '${v['year'] ?? ''} · ${v['currency'] ?? 'KES'} ${((v['price'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)} · ${v['seller_name'] ?? ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _chip(
                                  sold ? 'Sold' : ms,
                                  sold
                                      ? Colors.grey
                                      : ms == 'approved'
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => setState(() => _selectedVehicle = v),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
    );
  }

  // ═══ Detail View = Control Center ═══
  Widget _buildDetailView() {
    final v = _selectedVehicle!;
    final id = v['id'] as String? ?? '';
    final mk = v['make'] as String? ?? '';
    final md = v['model'] as String? ?? '';
    final yr = v['year'] as int? ?? 0;
    final pr = (v['price'] as num?)?.toDouble() ?? 0;
    final cu = v['currency'] as String? ?? 'KES';
    final mi = v['mileage_km'] as int? ?? 0;
    final sold = v['is_sold'] == true;
    final ms = v['moderation_status'] as String? ?? 'pending';
    final images = (v['image_urls'] as List<dynamic>?)?.cast<String>() ?? [];
    final docUrls =
        (v['document_urls'] as List<dynamic>?)?.cast<String>() ?? [];

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedVehicle = null),
        ),
        title: Text('$mk $md ($yr)'),
        actions: [
          if (!sold && ms == 'pending') ...[
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              tooltip: 'Approve',
              onPressed: () => _approveVehicle(id),
            ),
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.red),
              tooltip: 'Reject',
              onPressed: () => _rejectVehicle(id),
            ),
          ],
          if (!sold)
            IconButton(
              icon: Icon(
                v['is_featured'] == true ? Icons.star : Icons.star_border,
                color: Colors.amber,
              ),
              tooltip: 'Feature',
              onPressed: () => _toggleFeature(id, v['is_featured'] != true),
            ),
          if (!sold)
            IconButton(
              icon: const Icon(Icons.check, color: Colors.grey),
              tooltip: 'Mark as Sold',
              onPressed: () => _markSold(id),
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
                color:
                    (sold
                            ? Colors.grey
                            : ms == 'approved'
                            ? Colors.green
                            : Colors.orange)
                        .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color:
                      (sold
                              ? Colors.grey
                              : ms == 'approved'
                              ? Colors.green
                              : Colors.orange)
                          .withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.directions_car,
                    color: sold
                        ? Colors.grey
                        : ms == 'approved'
                        ? Colors.green
                        : Colors.orange,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sold ? 'SOLD' : ms.toUpperCase(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: sold
                              ? Colors.grey
                              : ms == 'approved'
                              ? Colors.green
                              : Colors.orange,
                        ),
                      ),
                      Text(
                        '$cu ${pr.toStringAsFixed(0)} · $mi km',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Vehicle Photos
            if (images.isNotEmpty) ...[
              AdminDetailCard(title: 'Vehicle Photos', items: []),
              const SizedBox(height: 8),
              SizedBox(
                height: 180,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _previewImage(images[i], 'Vehicle Photo $i'),
                    child: Container(
                      width: 240,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          images[i],
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.broken_image,
                            size: 40,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Vehicle Info
            AdminDetailCard(
              title: 'Vehicle Details',
              items: [
                AdminDetailItem(label: 'Make', value: mk),
                AdminDetailItem(label: 'Model', value: md),
                AdminDetailItem(label: 'Year', value: yr.toString()),
                AdminDetailItem(
                  label: 'Price',
                  value: '$cu ${pr.toStringAsFixed(0)}',
                  highlight: true,
                ),
                AdminDetailItem(label: 'Mileage', value: '$mi km'),
                AdminDetailItem(
                  label: 'VIN / Chassis',
                  value:
                      v['vin_number']?.toString() ??
                      v['chassis_number']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Engine',
                  value:
                      v['engine_type']?.toString() ??
                      v['fuel_type']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Transmission',
                  value: v['transmission']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Color',
                  value: v['color']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Condition',
                  value: v['condition']?.toString() ?? 'N/A',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Owner/Seller Info
            AdminDetailCard(
              title: 'Seller & Ownership',
              items: [
                AdminDetailItem(
                  label: 'Seller',
                  value:
                      v['seller_name']?.toString() ??
                      v['seller_id']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Location',
                  value:
                      v['location']?.toString() ??
                      v['area']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Country',
                  value: v['country_code']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Ownership Type',
                  value: v['ownership_type']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Number of Owners',
                  value: v['owner_count']?.toString() ?? 'N/A',
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Registration / Documents
            if (docUrls.isNotEmpty) ...[
              AdminDetailCard(
                title: 'Documents & Registration',
                items: [
                  AdminDetailItem(
                    label: 'Documents',
                    value: '${docUrls.length} uploaded',
                    highlight: true,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 180,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: docUrls.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _previewImage(docUrls[i], 'Document $i'),
                    child: Container(
                      width: MediaQuery.of(context).size.width * 0.42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.blue.shade200,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(8),
                              ),
                              child: Image.network(
                                docUrls[i],
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.description,
                                  size: 40,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(4),
                            child: Text(
                              'Doc #${i + 1}',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Inspection Reports
            if (v['inspection_report'] != null) ...[
              AdminDetailCard(
                title: 'Inspection Report',
                items: [
                  AdminDetailItem(
                    label: 'Report',
                    value: v['inspection_report']?.toString() ?? '',
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // Admin History
            AdminDetailCard(
              title: 'Admin Decision History',
              items: [
                AdminDetailItem(label: 'Listed', value: _fmt(v['created_at'])),
                if (v['approved_at'] != null)
                  AdminDetailItem(
                    label: 'Approved',
                    value: _fmt(v['approved_at']),
                  ),
                if (v['rejection_reason'] != null)
                  AdminDetailItem(
                    label: 'Rejected',
                    value: v['rejection_reason'].toString(),
                    warning: true,
                  ),
                if (v['sold_at'] != null)
                  AdminDetailItem(label: 'Sold', value: _fmt(v['sold_at'])),
              ],
            ),
            const SizedBox(height: 24),

            // Action Buttons
            if (!sold) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: ms == 'pending'
                          ? () => _approveVehicle(id)
                          : null,
                      icon: const Icon(Icons.check_circle, color: Colors.green),
                      label: const Text('Approve Listing'),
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
                      onPressed: ms == 'pending'
                          ? () => _rejectVehicle(id)
                          : null,
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      label: const Text('Reject Listing'),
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
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () =>
                          _toggleFeature(id, v['is_featured'] != true),
                      icon: Icon(
                        v['is_featured'] == true
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber,
                      ),
                      label: Text(
                        v['is_featured'] == true
                            ? 'Remove Feature'
                            : 'Feature Vehicle',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.amber.shade50,
                        foregroundColor: Colors.amber.shade900,
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _markSold(id),
                      icon: const Icon(Icons.check, color: Colors.grey),
                      label: const Text('Mark as Sold'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey.shade100,
                        foregroundColor: Colors.grey.shade700,
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ─── Actions ───
  Future<void> _approveVehicle(String id) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.approveVehicle(id);
    await _audit(repo, 'approve_vehicle', id);
    ref.invalidate(adminVehiclesProvider(null));
    setState(() => _selectedVehicle = null);
  }

  void _rejectVehicle(String id) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Reject Vehicle',
        icon: Icons.cancel,
        iconColor: Colors.red,
        confirmLabel: 'Reject',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.rejectVehicle(id, ctrl.text);
          await _audit(repo, 'reject_vehicle', id);
          ref.invalidate(adminVehiclesProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedVehicle = null);
        },
        children: [
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Rejection Reason',
              hintText: 'Documents unclear',
              border: OutlineInputBorder(),
            ),
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  Future<void> _toggleFeature(String id, bool feature) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.featureVehicle(id, feature);
    await _audit(repo, feature ? 'feature_vehicle' : 'unfeature_vehicle', id);
    ref.invalidate(adminVehiclesProvider(null));
    setState(() => _selectedVehicle = null);
  }

  Future<void> _markSold(String id) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.markVehicleSold(id);
    await _audit(repo, 'mark_vehicle_sold', id);
    ref.invalidate(adminVehiclesProvider(null));
    setState(() => _selectedVehicle = null);
  }

  void _previewImage(String url, String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: Text(title),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image, size: 80),
                ),
              ),
            ),
          ],
        ),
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
        category: 'vehicle',
      );
    } catch (_) {}
  }

  Widget _chip(String l, Color c) => Container(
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
    if (d == null) return 'N/A';
    try {
      final dt = d is DateTime ? d : DateTime.parse(d.toString());
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return d.toString();
    }
  }
}
