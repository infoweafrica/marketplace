import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/job.dart';
import '../providers/job_provider.dart';

class EmployerDashboardScreen extends ConsumerWidget {
  const EmployerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final jobsAsync = ref.watch(employerJobsProvider(user?.uid ?? ''));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Employer Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Post a Job',
            onPressed: () => context.push('/employer/post-job'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
          ),
        ],
      ),
      body: jobsAsync.when(
        data: (jobs) {
          if (jobs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.work_outline,
                    size: 64,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No jobs posted yet',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Post your first job opening',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/employer/post-job'),
                    icon: const Icon(Icons.add),
                    label: const Text('Post a Job'),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async =>
                ref.invalidate(employerJobsProvider(user?.uid ?? '')),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: jobs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _JobCard(job: jobs[index], theme: theme),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }
}

class _JobCard extends ConsumerWidget {
  final JobPost job;
  final ThemeData theme;
  const _JobCard({required this.job, required this.theme});

  (String, Color) _statusInfo() {
    if (job.isFilled) return ('Filled', Colors.blueGrey);
    if (job.isExpired) return ('Expired', Colors.red);
    if (job.moderationStatus == 'approved' || job.status == 'active') {
      return ('Active', Colors.green);
    }
    return ('Pending Review', Colors.orange);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this job posting?'),
        content: Text('"${job.title}" will be removed and applicants will no longer be able to apply.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(jobRepositoryProvider).deleteJobPost(job.id);
    ref.invalidate(employerJobsProvider(job.employerId));
  }

  Future<void> _markAsFilled(WidgetRef ref) async {
    await ref.read(jobRepositoryProvider).updateJobPost(job.id, {'status': 'filled'});
    ref.invalidate(employerJobsProvider(job.employerId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (statusLabel, statusColor) = _statusInfo();
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/employer/jobs/${job.id}/applicants', extra: job.title),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      job.title,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: statusColor),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (action) {
                      switch (action) {
                        case 'applicants':
                          context.push('/employer/jobs/${job.id}/applicants', extra: job.title);
                          break;
                        case 'edit':
                          context.push('/employer/post-job', extra: job);
                          break;
                        case 'filled':
                          _markAsFilled(ref);
                          break;
                        case 'delete':
                          _confirmDelete(context, ref);
                          break;
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'applicants', child: Text('View Applicants')),
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      if (!job.isFilled)
                        const PopupMenuItem(value: 'filled', child: Text('Mark as Filled')),
                      const PopupMenuItem(value: 'delete', child: Text('Delete', style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                job.location.isNotEmpty ? job.location : 'Remote',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              Text(
                job.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              _ApplicantSummary(jobId: job.id),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApplicantSummary extends ConsumerWidget {
  final String jobId;
  const _ApplicantSummary({required this.jobId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(jobApplicationsProvider(jobId));
    return appsAsync.when(
      data: (apps) {
        if (apps.isEmpty) {
          return Text(
            'No applicants yet',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          );
        }
        final byStage = <String, int>{};
        for (final a in apps) {
          byStage[a.status] = (byStage[a.status] ?? 0) + 1;
        }
        return Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${apps.length} applicant${apps.length == 1 ? '' : 's'}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            for (final entry in byStage.entries) _stageChip(entry.key, entry.value),
          ],
        );
      },
      loading: () => const SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2)),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _stageChip(String stage, int count) {
    final color = switch (stage) {
      'shortlisted' => Colors.blue,
      'interviewing' => Colors.purple,
      'offer_sent' => Colors.orange,
      'hired' => Colors.green,
      'rejected' => Colors.red,
      _ => Colors.grey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
      child: Text(
        '${stage.replaceAll('_', ' ')}: $count',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
