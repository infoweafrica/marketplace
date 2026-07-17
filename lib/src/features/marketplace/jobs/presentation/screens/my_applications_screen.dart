import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/job_provider.dart';

/// Job Seeker's application tracker — see all their applications
class MyApplicationsScreen extends ConsumerStatefulWidget {
  const MyApplicationsScreen({super.key});
  @override
  ConsumerState<MyApplicationsScreen> createState() =>
      _MyApplicationsScreenState();
}

class _MyApplicationsScreenState extends ConsumerState<MyApplicationsScreen> {
  String _filter =
      'all'; // all, pending, shortlisted, interviewing, hired, rejected

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final async = ref.watch(jobApplicationsByUserProvider(user?.uid ?? ''));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('My Applications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.invalidate(jobApplicationsByUserProvider(user?.uid ?? '')),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _filterChip('All', 'all'),
                  const SizedBox(width: 6),
                  _filterChip('Pending', 'pending'),
                  const SizedBox(width: 6),
                  _filterChip('Shortlisted', 'shortlisted'),
                  const SizedBox(width: 6),
                  _filterChip('Interviewing', 'interviewing'),
                  const SizedBox(width: 6),
                  _filterChip('Hired', 'hired'),
                  const SizedBox(width: 6),
                  _filterChip('Rejected', 'rejected'),
                ],
              ),
            ),
          ),
          Expanded(
            child: async.when(
              data: (apps) => apps.isEmpty
                  ? const Center(
                      child: Text(
                        'No applications yet\nApply for jobs to see them here!',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: apps.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (ctx, i) {
                        final a = apps[i];
                        final st = a.status;
                        if (_filter != 'all' && st != _filter) {
                          return const SizedBox.shrink();
                        }
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _pipeColor(st).withValues(alpha: 0.15),
                            child: Icon(
                              Icons.work,
                              color: _pipeColor(st),
                              size: 20,
                            ),
                          ),
                          title: _JobTitleLabel(jobId: a.jobId),
                          subtitle: Text(
                            'Applied ${_fmt(a.appliedAt)}',
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: _pipeChip(st),
                        );
                      },
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value) => FilterChip(
    label: Text(label, style: const TextStyle(fontSize: 11)),
    selected: _filter == value,
    onSelected: (_) => setState(() => _filter = value),
  );
  Color _pipeColor(String s) => switch (s) {
    'shortlisted' => Colors.blue,
    'interviewing' => Colors.purple,
    'offer_sent' => Colors.orange,
    'hired' => Colors.green,
    'rejected' => Colors.red,
    _ => Colors.grey,
  };
  Widget _pipeChip(String s) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: _pipeColor(s).withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      s.replaceAll('_', ' '),
      style: TextStyle(
        color: _pipeColor(s),
        fontSize: 10,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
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

class _JobTitleLabel extends ConsumerWidget {
  final String jobId;
  const _JobTitleLabel({required this.jobId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobAsync = ref.watch(jobDetailProvider(jobId));
    return jobAsync.when(
      data: (job) => Text(
        job?.title ?? 'Job Application',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      loading: () => const Text('Loading…', style: TextStyle(fontWeight: FontWeight.w600)),
      error: (_, __) => const Text('Job Application', style: TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
