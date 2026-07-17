import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';

/// Jobs Ecosystem admin: Seekers, Employers, Applications, Interviews
class AdminJobsEcosystemScreen extends ConsumerStatefulWidget {
  const AdminJobsEcosystemScreen({super.key});
  @override
  ConsumerState<AdminJobsEcosystemScreen> createState() =>
      _AdminJobsEcosystemScreenState();
}

class _AdminJobsEcosystemScreenState
    extends ConsumerState<AdminJobsEcosystemScreen>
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
        title: const Text('Jobs Ecosystem'),
        bottom: TabBar(
          controller: _tab,
          tabs: const [
            Tab(icon: Icon(Icons.person_search), text: 'Seekers'),
            Tab(icon: Icon(Icons.business), text: 'Employers'),
            Tab(icon: Icon(Icons.assignment), text: 'Applications'),
            Tab(icon: Icon(Icons.event), text: 'Interviews'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _buildSeekersTab(),
          _buildEmployersTab(),
          _buildApplicationsTab(),
          _buildInterviewsTab(),
        ],
      ),
    );
  }

  Widget _buildSeekersTab() {
    final a = ref.watch(adminJobSeekersProvider(null));
    return a.when(
      data: (items) => items.isEmpty
          ? const Center(child: Text('No job seekers'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final s = items[i];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.withValues(alpha: 0.15),
                    child: const Icon(
                      Icons.person,
                      color: Colors.blue,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    s['display_name'] as String? ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${s['skills'] is List ? (s['skills'] as List).take(3).join(', ') : ''} · ${s['years_experience'] ?? 0}yrs · ${s['location'] ?? ''}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _chip(
                        s['is_verified'] == true ? 'Verified' : 'Pending',
                        s['is_verified'] == true ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () => _showSeekerDetail(s),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
    );
  }

  void _showSeekerDetail(Map<String, dynamic> s) {
    final id = s['id'] as String? ?? '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s['display_name'] as String? ?? 'Job Seeker Profile'),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (s['photo_url'] != null)
                  Center(
                    child: CircleAvatar(
                      radius: 40,
                      backgroundImage: NetworkImage(s['photo_url'] as String),
                    ),
                  ),
                const SizedBox(height: 12),
                AdminDetailCard(
                  title: 'Profile',
                  items: [
                    AdminDetailItem(
                      label: 'Name',
                      value: s['display_name']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Headline',
                      value: s['headline']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Location',
                      value: s['location']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Experience',
                      value: '${s['years_experience'] ?? 0} years',
                    ),
                    AdminDetailItem(
                      label: 'Education',
                      value: s['education_level']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Desired Salary',
                      value:
                          '${s['currency'] ?? 'KES'} ${s['desired_salary_min'] ?? '-'} - ${s['desired_salary_max'] ?? '-'}',
                    ),
                    AdminDetailItem(
                      label: 'Verified',
                      value: s['is_verified'] == true ? 'Yes' : 'No',
                      highlight: s['is_verified'] == true,
                    ),
                  ],
                ),
                if (s['skills'] is List &&
                    (s['skills'] as List).isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Skills', style: Theme.of(ctx).textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 4,
                    children: (s['skills'] as List)
                        .map((sk) => _chip(sk.toString(), Colors.blue))
                        .toList(),
                  ),
                ],
                if (s['cv_url'] != null) ...[
                  const SizedBox(height: 12),
                  AdminDetailCard(
                    title: 'CV Document',
                    items: [
                      AdminDetailItem(
                        label: 'CV File',
                        value: s['cv_filename']?.toString() ?? 'cv.pdf',
                        highlight: true,
                      ),
                    ],
                  ),
                ],
                if (s['languages'] is List &&
                    (s['languages'] as List).isNotEmpty) ...[
                  const SizedBox(height: 8),
                  AdminDetailCard(
                    title: 'Languages',
                    items: (s['languages'] as List)
                        .map(
                          (l) =>
                              AdminDetailItem(label: l.toString(), value: ''),
                        )
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          if (s['is_verified'] != true)
            FilledButton(
              onPressed: () async {
                await ref.read(adminRepositoryProvider).verifyJobSeeker(id);
                await _audit('verify_seeker', id);
                ref.invalidate(adminJobSeekersProvider(null));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Verify Profile'),
            ),
        ],
      ),
    );
  }

  Widget _buildEmployersTab() {
    final a = ref.watch(adminEmployersProvider(null));
    return a.when(
      data: (items) => items.isEmpty
          ? const Center(child: Text('No employers'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final e = items[i];
                final iv = e['is_verified'] == true;
                final ia = e['is_active'] == true;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepPurple.withValues(alpha: 0.15),
                    child: const Icon(
                      Icons.business,
                      color: Colors.deepPurple,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    e['company_name'] as String? ?? 'Unknown',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      decoration: ia ? null : TextDecoration.lineThrough,
                    ),
                  ),
                  subtitle: Text(
                    '${e['industry'] ?? ''} · ${e['company_size'] ?? ''} · ${e['active_jobs'] ?? 0} jobs',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _chip(
                        iv ? 'Verified' : 'Pending',
                        iv ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  onTap: () => _showEmployerDetail(e),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
    );
  }

  void _showEmployerDetail(Map<String, dynamic> e) {
    final id = e['id'] as String? ?? '';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(e['company_name'] as String? ?? 'Employer Profile'),
        content: SizedBox(
          width: 500,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (e['company_logo_url'] != null)
                  Center(
                    child: CircleAvatar(
                      radius: 40,
                      backgroundImage: NetworkImage(
                        e['company_logo_url'] as String,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                AdminDetailCard(
                  title: 'Company Profile',
                  items: [
                    AdminDetailItem(
                      label: 'Company',
                      value: e['company_name']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Industry',
                      value: e['industry']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Size',
                      value: e['company_size']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Website',
                      value: e['company_website']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Description',
                      value: e['company_description']?.toString() ?? '',
                    ),
                    AdminDetailItem(
                      label: 'Active Jobs',
                      value: '${e['active_jobs'] ?? 0}',
                    ),
                    AdminDetailItem(
                      label: 'Total Hires',
                      value: '${e['total_hires'] ?? 0}',
                      highlight: true,
                    ),
                    AdminDetailItem(
                      label: 'Rating',
                      value: e['employer_rating'] != null
                          ? '${e['employer_rating']}/5.0'
                          : 'N/A',
                    ),
                    AdminDetailItem(
                      label: 'Verified',
                      value: e['is_verified'] == true ? 'Yes' : 'No',
                      highlight: e['is_verified'] == true,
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
          if (e['is_verified'] != true)
            FilledButton(
              onPressed: () async {
                await ref.read(adminRepositoryProvider).verifyEmployer(id);
                await _audit('verify_employer', id);
                ref.invalidate(adminEmployersProvider(null));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Verify Employer'),
            ),
        ],
      ),
    );
  }

  Widget _buildApplicationsTab() {
    final a = ref.watch(adminJobApplicationsProvider(null));
    return a.when(
      data: (apps) => apps.isEmpty
          ? const Center(child: Text('No applications'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: apps.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final app = apps[i];
                final st =
                    app['pipeline_status'] as String? ??
                    app['status'] as String? ??
                    'pending';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _pipeColor(st).withValues(alpha: 0.15),
                    child: Icon(_pipeIcon(st), color: _pipeColor(st), size: 20),
                  ),
                  title: Text(
                    app['applicant_name'] as String? ?? 'Applicant',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    'Job: ${_shortId(app['job_id']?.toString())} · ${app['applied_at'] != null ? _fmt(app['applied_at']) : ''}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _pipeChip(st),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert, size: 18),
                        onSelected: (act) =>
                            _updatePipeline(app['id'] as String? ?? '', act),
                        itemBuilder: (_) => [
                          if (st == 'pending' || st == 'viewed')
                            const PopupMenuItem(
                              value: 'shortlisted',
                              child: Text('Shortlist'),
                            ),
                          if (st == 'shortlisted')
                            const PopupMenuItem(
                              value: 'interviewing',
                              child: Text('Interview'),
                            ),
                          if (st == 'interviewing')
                            const PopupMenuItem(
                              value: 'offer_sent',
                              child: Text('Send Offer'),
                            ),
                          if (st != 'hired')
                            const PopupMenuItem(
                              value: 'hired',
                              child: Text('Hire'),
                            ),
                          if (st != 'rejected')
                            PopupMenuItem(
                              value: 'rejected',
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

  void _updatePipeline(String id, String status) async {
    await _audit('pipeline_$status', id);
    ref.invalidate(adminJobApplicationsProvider(null));
  }

  Widget _buildInterviewsTab() {
    final a = ref.watch(adminInterviewsProvider(null));
    return a.when(
      data: (ivs) => ivs.isEmpty
          ? const Center(child: Text('No interviews'))
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: ivs.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final iv = ivs[i];
                final st = iv['status'] as String? ?? 'scheduled';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _intColor(st).withValues(alpha: 0.15),
                    child: Icon(Icons.event, color: _intColor(st), size: 20),
                  ),
                  title: Text(
                    '${iv['applicant_id'] ?? ''} × ${iv['employer_id'] ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${iv['interview_type'] ?? 'in_person'} · ${iv['scheduled_at'] != null ? _fmt(iv['scheduled_at']) : 'TBD'}',
                  ),
                  trailing: _chip(
                    st.replaceAll('_', ' ').toUpperCase(),
                    _intColor(st),
                  ),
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
            category: 'jobs',
          );
    } catch (_) {}
  }

  Color _pipeColor(String s) => switch (s) {
    'shortlisted' => Colors.blue,
    'interviewing' => Colors.purple,
    'offer_sent' => Colors.orange,
    'hired' => Colors.green,
    'rejected' => Colors.red,
    'viewed' => Colors.teal,
    _ => Colors.grey,
  };
  IconData _pipeIcon(String s) => switch (s) {
    'shortlisted' => Icons.star,
    'interviewing' => Icons.groups,
    'offer_sent' => Icons.mail,
    'hired' => Icons.check_circle,
    'rejected' => Icons.cancel,
    'viewed' => Icons.visibility,
    _ => Icons.pending,
  };
  Widget _pipeChip(String s) {
    final c = _pipeColor(s);
    final l = s.replaceAll('_', ' ');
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

  Color _intColor(String s) => switch (s) {
    'confirmed' => Colors.green,
    'completed' => Colors.blue,
    'cancelled' => Colors.red,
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
  String _shortId(String? s) {
    if (s == null) return '';
    return s.length > 8 ? s.substring(0, 8) : s;
  }

  String _fmt(dynamic d) {
    if (d == null) return '';
    try {
      final dt = d is DateTime ? d : DateTime.parse(d.toString());
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return '';
    }
  }
}
