import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// Properties control center: list → full detail → actions
class AdminPropertiesScreen extends ConsumerStatefulWidget {
  const AdminPropertiesScreen({super.key});
  @override
  ConsumerState<AdminPropertiesScreen> createState() =>
      _AdminPropertiesScreenState();
}

class _AdminPropertiesScreenState extends ConsumerState<AdminPropertiesScreen> {
  String _filter = 'all';
  String _search = '';
  Map<String, dynamic>? _selectedProperty;

  @override
  Widget build(BuildContext context) {
    if (_selectedProperty != null) return _buildDetailView();
    return _buildListView();
  }

  Widget _buildListView() {
    final async = ref.watch(adminPropertiesProvider(null));
    return async.when(
      data: (items) {
        var filtered = items.where((p) {
          final ms = p['moderation_status'] as String? ?? 'pending';
          final sold = p['is_sold_or_rented'] == true;
          if (_filter == 'pending' && ms != 'pending') return false;
          if (_filter == 'approved' && ms != 'approved') return false;
          if (_filter == 'sold' && !sold) return false;
          if (_search.isNotEmpty) {
            final txt =
                '${p['title'] ?? ''} ${p['agent_name'] ?? ''}'.toLowerCase();
            if (!txt.contains(_search.toLowerCase())) return false;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            leading: const BackButton(),
            title: const Text('Property Management'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.invalidate(adminPropertiesProvider(null)),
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
                          hintText: 'Search properties...',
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
                        ButtonSegment(value: 'all', label: Text('All', style: TextStyle(fontSize: 11))),
                        ButtonSegment(value: 'pending', label: Text('Pending', style: TextStyle(fontSize: 11))),
                        ButtonSegment(value: 'approved', label: Text('Approved', style: TextStyle(fontSize: 11))),
                        ButtonSegment(value: 'sold', label: Text('Sold', style: TextStyle(fontSize: 11))),
                      ],
                      selected: {_filter},
                      onSelectionChanged: (s) => setState(() => _filter = s.first),
                      style: const ButtonStyle(visualDensity: VisualDensity.compact),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? const Center(child: Text('No properties found'))
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final p = filtered[i];
                          final sold = p['is_sold_or_rented'] == true;
                          final ms = p['moderation_status'] as String? ?? 'pending';
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: (sold
                                      ? Colors.grey
                                      : ms == 'approved'
                                          ? Colors.green
                                          : Colors.orange)
                                  .withValues(alpha: 0.15),
                              child: Icon(
                                Icons.home_work,
                                color: sold
                                    ? Colors.grey
                                    : ms == 'approved'
                                        ? Colors.green
                                        : Colors.orange,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              p['title']?.toString() ?? '',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: sold ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            subtitle: Text(
                              '${p['currency'] ?? 'MWK'} ${((p['price'] as num?)?.toDouble() ?? 0).toStringAsFixed(0)} · ${p['agent_name'] ?? ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _chip(
                                  sold ? 'Sold/Rented' : ms,
                                  sold ? Colors.grey : ms == 'approved' ? Colors.green : Colors.orange,
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right),
                              ],
                            ),
                            onTap: () => setState(() => _selectedProperty = p),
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
    final p = _selectedProperty!;
    final id = p['id'] as String? ?? '';
    final title = p['title'] as String? ?? '';
    final pr = (p['price'] as num?)?.toDouble() ?? 0;
    final cu = p['currency'] as String? ?? 'MWK';
    final sold = p['is_sold_or_rented'] == true;
    final ms = p['moderation_status'] as String? ?? 'pending';
    final images = (p['image_urls'] as List<dynamic>?)?.cast<String>() ?? [];
    final listingType = p['listing_type'] as String? ?? 'sale';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedProperty = null),
        ),
        title: Text(title),
        actions: [
          if (!sold && ms == 'pending') ...[
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              tooltip: 'Approve',
              onPressed: () => _approveProperty(id),
            ),
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.red),
              tooltip: 'Reject',
              onPressed: () => _rejectProperty(id),
            ),
          ],
          if (!sold)
            IconButton(
              icon: Icon(
                p['is_featured'] == true ? Icons.star : Icons.star_border,
                color: Colors.amber,
              ),
              tooltip: 'Feature',
              onPressed: () => _toggleFeature(id, p['is_featured'] != true),
            ),
          if (!sold)
            IconButton(
              icon: const Icon(Icons.check, color: Colors.grey),
              tooltip: listingType == 'rent' ? 'Mark as Rented' : 'Mark as Sold',
              onPressed: () => _markSoldOrRented(id),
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
                color: (sold ? Colors.grey : ms == 'approved' ? Colors.green : Colors.orange)
                    .withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: (sold ? Colors.grey : ms == 'approved' ? Colors.green : Colors.orange)
                      .withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.home_work,
                    color: sold ? Colors.grey : ms == 'approved' ? Colors.green : Colors.orange,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sold ? (listingType == 'rent' ? 'RENTED' : 'SOLD') : ms.toUpperCase(),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: sold ? Colors.grey : ms == 'approved' ? Colors.green : Colors.orange,
                        ),
                      ),
                      Text(
                        '$cu ${pr.toStringAsFixed(0)}',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (images.isNotEmpty) ...[
              const AdminDetailCard(title: 'Property Photos', items: []),
              const SizedBox(height: 8),
              SizedBox(
                height: 180,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => _previewImage(images[i], 'Property Photo $i'),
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
                          errorBuilder: (_, __, ___) =>
                              const Icon(Icons.broken_image, size: 40, color: Colors.grey),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            AdminDetailCard(
              title: 'Property Details',
              items: [
                AdminDetailItem(label: 'Type', value: p['property_type']?.toString() ?? 'N/A'),
                AdminDetailItem(label: 'Listing', value: listingType == 'rent' ? 'For Rent' : 'For Sale'),
                AdminDetailItem(label: 'Price', value: '$cu ${pr.toStringAsFixed(0)}', highlight: true),
                AdminDetailItem(label: 'Bedrooms', value: p['bedrooms']?.toString() ?? 'N/A'),
                AdminDetailItem(label: 'Bathrooms', value: p['bathrooms']?.toString() ?? 'N/A'),
                AdminDetailItem(label: 'Size', value: p['size_sqm'] != null ? '${p['size_sqm']} sqm' : 'N/A'),
                AdminDetailItem(label: 'Furnished', value: p['furnished'] == true ? 'Yes' : 'No'),
              ],
            ),
            const SizedBox(height: 12),
            AdminDetailCard(
              title: 'Agent & Location',
              items: [
                AdminDetailItem(label: 'Agent', value: p['agent_name']?.toString() ?? p['agent_id']?.toString() ?? 'N/A'),
                AdminDetailItem(label: 'Location', value: p['location']?.toString() ?? 'N/A'),
                AdminDetailItem(label: 'Area', value: p['area']?.toString() ?? 'N/A'),
                AdminDetailItem(label: 'Country', value: p['country_code']?.toString() ?? 'N/A'),
              ],
            ),
            const SizedBox(height: 12),
            AdminDetailCard(
              title: 'Admin Decision History',
              items: [
                AdminDetailItem(label: 'Listed', value: _fmt(p['created_at'])),
                if (p['rejection_reason'] != null)
                  AdminDetailItem(label: 'Rejected', value: p['rejection_reason'].toString(), warning: true),
              ],
            ),
            const SizedBox(height: 24),
            if (!sold) ...[
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: ms == 'pending' ? () => _approveProperty(id) : null,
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
                      onPressed: ms == 'pending' ? () => _rejectProperty(id) : null,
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
                      onPressed: () => _toggleFeature(id, p['is_featured'] != true),
                      icon: Icon(
                        p['is_featured'] == true ? Icons.star : Icons.star_border,
                        color: Colors.amber,
                      ),
                      label: Text(p['is_featured'] == true ? 'Remove Feature' : 'Feature Property'),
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
                      onPressed: () => _markSoldOrRented(id),
                      icon: const Icon(Icons.check, color: Colors.grey),
                      label: Text(listingType == 'rent' ? 'Mark as Rented' : 'Mark as Sold'),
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
  Future<void> _approveProperty(String id) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.approveProperty(id);
    await _audit(repo, 'approve_property', id);
    ref.invalidate(adminPropertiesProvider(null));
    setState(() => _selectedProperty = null);
  }

  void _rejectProperty(String id) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Reject Property',
        icon: Icons.cancel,
        iconColor: Colors.red,
        confirmLabel: 'Reject',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.rejectProperty(id, ctrl.text);
          await _audit(repo, 'reject_property', id);
          ref.invalidate(adminPropertiesProvider(null));
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedProperty = null);
        },
        children: [
          TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              labelText: 'Rejection Reason',
              hintText: 'Photos unclear',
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
    await repo.featureProperty(id, feature);
    await _audit(repo, feature ? 'feature_property' : 'unfeature_property', id);
    ref.invalidate(adminPropertiesProvider(null));
    setState(() => _selectedProperty = null);
  }

  Future<void> _markSoldOrRented(String id) async {
    final repo = ref.read(adminRepositoryProvider);
    await repo.markPropertySoldOrRented(id);
    await _audit(repo, 'mark_property_sold_or_rented', id);
    ref.invalidate(adminPropertiesProvider(null));
    setState(() => _selectedProperty = null);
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
                  errorBuilder: (_, __, ___) => const Icon(Icons.broken_image, size: 80),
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
        category: 'property',
      );
    } catch (_) {}
  }

  Widget _chip(String l, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(l, style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w600)),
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
