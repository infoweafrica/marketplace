import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';

/// Services Ecosystem admin: Providers, Listings, Bookings, Role Approvals
class AdminServicesScreen extends ConsumerStatefulWidget {
  const AdminServicesScreen({super.key});
  @override
  ConsumerState<AdminServicesScreen> createState() =>
      _AdminServicesScreenState();
}

class _AdminServicesScreenState extends ConsumerState<AdminServicesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;
  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('Services Ecosystem'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.engineering), text: 'Providers'),
            Tab(icon: Icon(Icons.list_alt), text: 'Listings'),
            Tab(icon: Icon(Icons.book_online), text: 'Bookings'),
            Tab(icon: Icon(Icons.approval), text: 'Approvals'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _buildProvidersTab(),
          _buildListingsTab(),
          _buildBookingsTab(),
          _buildApprovalsTab(),
        ],
      ),
    );
  }

  Widget _buildProvidersTab() {
    final a = ref.watch(adminServiceProvidersProvider);
    return a.when(
      data: (items) => items.isEmpty
          ? const Center(child: Text('No service providers'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final p = items[i];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _svcColor(
                      p['service_type'] as String? ?? '',
                    ).withValues(alpha: 0.15),
                    child: Icon(
                      _svcIcon(p['service_type'] as String? ?? ''),
                      color: _svcColor(p['service_type'] as String? ?? ''),
                      size: 20,
                    ),
                  ),
                  title: Text(
                    p['business_name'] as String? ??
                        p['user_id'] as String? ??
                        'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${p['service_type'] ?? ''} · ${p['location'] ?? ''} · ⭐ ${p['rating'] ?? 0} · ${p['completed_jobs'] ?? 0} jobs',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _chip(
                        p['is_verified'] == true ? 'Verified' : 'Pending',
                        p['is_verified'] == true ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () => _showProviderDetail(p),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
    );
  }

  void _showProviderDetail(Map<String, dynamic> p) {
    final id = p['id'] as String? ?? '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(p['business_name'] as String? ?? 'Service Provider'),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (p['photo_url'] != null)
                  Center(
                    child: CircleAvatar(
                      radius: 40,
                      backgroundImage: NetworkImage(p['photo_url'] as String),
                    ),
                  ),
                const SizedBox(height: 12),
                AdminDetailCard(
                  title: 'Provider Profile',
                  items: [
                    AdminDetailItem(
                      label: 'Business Name',
                      value: p['business_name']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Service Type',
                      value: p['service_type']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Description',
                      value: p['description']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Location',
                      value: '${p['city'] ?? ''}, ${p['country_code'] ?? ''}',
                    ),
                    AdminDetailItem(
                      label: 'Hourly Rate',
                      value: p['hourly_rate'] != null
                          ? '${p['currency'] ?? 'KES'} ${p['hourly_rate']}'
                          : 'N/A',
                    ),
                    AdminDetailItem(
                      label: 'Daily Rate',
                      value: p['daily_rate'] != null
                          ? '${p['currency'] ?? 'KES'} ${p['daily_rate']}'
                          : 'N/A',
                    ),
                    AdminDetailItem(
                      label: 'Experience',
                      value: '${p['experience_years'] ?? 0} years',
                    ),
                    AdminDetailItem(
                      label: 'Completed Jobs',
                      value: '${p['completed_jobs'] ?? 0}',
                      highlight: true,
                    ),
                    AdminDetailItem(
                      label: 'Rating',
                      value: '⭐ ${p['rating'] ?? 0}',
                    ),
                    AdminDetailItem(
                      label: 'Verified',
                      value: p['is_verified'] == true ? 'Yes' : 'No',
                      highlight: p['is_verified'] == true,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          if (p['is_verified'] != true)
            FilledButton(
              onPressed: () async {
                final repo = ref.read(adminRepositoryProvider);
                await repo.verifyServiceProvider(id);
                await _audit('verify_service_provider', id);
                ref.invalidate(adminServiceProvidersProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Verify Provider'),
            ),
        ],
      ),
    );
  }

  Widget _buildListingsTab() {
    final a = ref.watch(adminServiceListingsProvider);
    return a.when(
      data: (items) => items.isEmpty
          ? const Center(child: Text('No service listings'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final l = items[i];
                final st = l['moderation_status'] as String? ?? 'pending';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _modColor(st).withValues(alpha: 0.15),
                    child: Icon(Icons.build, color: _modColor(st), size: 20),
                  ),
                  title: Text(
                    l['title'] as String? ?? 'Service',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${l['category'] ?? ''} · ${l['currency'] ?? 'KES'} ${(l['price'] as num?)?.toStringAsFixed(0) ?? '0'} · ${l['price_type'] ?? ''}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _chip(st.replaceAll('_', ' '), _modColor(st)),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert, size: 18),
                        onSelected: (act) async {
                          final repo = ref.read(adminRepositoryProvider);
                          final id = l['id'] as String? ?? '';
                          if (act == 'approve') {
                            await repo.approveServiceListing(id);
                            await _audit('approve_listing', id);
                          }
                          if (act == 'reject') {
                            await repo.rejectServiceListing(id, '');
                            await _audit('reject_listing', id);
                          }
                          ref.invalidate(adminServiceListingsProvider);
                        },
                        itemBuilder: (_) => [
                          if (st == 'pending')
                            const PopupMenuItem(
                              value: 'approve',
                              child: Text('Approve'),
                            ),
                          if (st == 'pending')
                            PopupMenuItem(
                              value: 'reject',
                              child: Text(
                                'Reject',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
    );
  }

  Widget _buildBookingsTab() {
    final a = ref.watch(adminServiceBookingsProvider);
    return a.when(
      data: (items) => items.isEmpty
          ? const Center(child: Text('No bookings'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final b = items[i];
                final st = b['status'] as String? ?? 'pending';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _bookingColor(st).withValues(alpha: 0.15),
                    child: Icon(
                      Icons.book_online,
                      color: _bookingColor(st),
                      size: 20,
                    ),
                  ),
                  title: Text(
                    '${b['customer_id'] ?? ''} → ${b['provider_id'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${b['currency'] ?? 'KES'} ${(b['price'] as num?)?.toStringAsFixed(0) ?? '0'} · ${b['scheduled_date'] ?? ''}',
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _chip(st.replaceAll('_', ' '), _bookingColor(st)),
                      if (b['rating'] != null)
                        Text(
                          '⭐ ${b['rating']}',
                          style: const TextStyle(fontSize: 9),
                        ),
                    ],
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
    );
  }

  Widget _buildApprovalsTab() {
    final a = ref.watch(adminRoleApprovalsProvider);
    return a.when(
      data: (items) => items.isEmpty
          ? const Center(child: Text('No pending approvals'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final r = items[i];
                final st = r['status'] as String? ?? 'pending';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        (st == 'pending'
                                ? Colors.orange
                                : st == 'approved'
                                ? Colors.green
                                : Colors.red)
                            .withValues(alpha: 0.15),
                    child: Icon(
                      Icons.approval,
                      color: st == 'pending'
                          ? Colors.orange
                          : st == 'approved'
                          ? Colors.green
                          : Colors.red,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    '${r['user_id'] ?? ''} → ${r['requested_role'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Status: ${st.replaceAll('_', ' ')} · ${r['admin_notes'] ?? ''}',
                  ),
                  trailing: st == 'pending'
                      ? PopupMenuButton<String>(
                          icon: const Icon(Icons.more_vert, size: 18),
                          onSelected: (act) {
                            if (act == 'approve') {
                              _audit('approve_role', r['id'] as String? ?? '');
                            }
                            if (act == 'reject') {
                              _audit('reject_role', r['id'] as String? ?? '');
                            }
                            ref.invalidate(adminRoleApprovalsProvider);
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'approve',
                              child: Text('Approve Role'),
                            ),
                            PopupMenuItem(
                              value: 'reject',
                              child: Text(
                                'Reject',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        )
                      : null,
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
    );
  }

  Future<void> _audit(String a, String id) async {
    try {
      await ref
          .read(adminRepositoryProvider)
          .sendAdminNotification(
            userId: null,
            title: 'AUDIT: $a',
            body: 'Entity: $id',
            type: 'audit',
            category: 'services',
          );
    } catch (_) {}
  }

  Color _svcColor(String t) => switch (t) {
    'plumber' => Colors.blue,
    'electrician' => Colors.yellow.shade800,
    'cleaner' => Colors.teal,
    'mechanic' => Colors.brown,
    'photographer' => Colors.purple,
    'driver_service' => Colors.orange,
    'builder' => Colors.red.shade700,
    'designer' => Colors.pink,
    'tutor' => Colors.indigo,
    _ => Colors.grey,
  };
  IconData _svcIcon(String t) => switch (t) {
    'plumber' => Icons.plumbing,
    'electrician' => Icons.electrical_services,
    'cleaner' => Icons.cleaning_services,
    'mechanic' => Icons.build,
    'photographer' => Icons.camera_alt,
    'driver_service' => Icons.local_shipping,
    'builder' => Icons.construction,
    'designer' => Icons.design_services,
    'tutor' => Icons.school,
    _ => Icons.engineering,
  };
  Color _modColor(String s) => switch (s) {
    'approved' => Colors.green,
    'rejected' => Colors.red,
    _ => Colors.orange,
  };
  Color _bookingColor(String s) => switch (s) {
    'confirmed' => Colors.blue,
    'in_progress' => Colors.purple,
    'completed' => Colors.green,
    'cancelled' => Colors.red,
    'disputed' => Colors.red.shade900,
    _ => Colors.orange,
  };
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
}
