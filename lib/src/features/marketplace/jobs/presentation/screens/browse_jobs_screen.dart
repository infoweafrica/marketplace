import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/domain/entities/user.dart';
import 'package:weafrica_marketplace/src/shared_widgets/listing_recommendation_bar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/job.dart';
import '../providers/job_provider.dart';
import '../providers/job_seeker_profile_provider.dart';
import '../../../notifications/presentation/services/notification_service.dart';

class BrowseJobsScreen extends ConsumerWidget {
  const BrowseJobsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final jobsAsync = ref.watch(jobsProvider);
    final user = ref.watch(currentUserProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('Find Jobs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
          ),
        ],
      ),
      body: jobsAsync.when(
        data: (jobs) {
          if (jobs.isEmpty) {
            return const Center(child: Text('No jobs available yet'));
          }
          return Column(
            children: [
              const ListingRecommendationBar(
                categoryLabel: 'Jobs',
                targetType: 'job',
                seeAllRoute: '/jobs',
              ),
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: jobs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _buildJobCard(context, jobs[index], theme, ref, user),
                ),
              ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildJobCard(
    BuildContext context,
    JobPost job,
    ThemeData theme,
    WidgetRef ref,
    WeAfricaUser? user,
  ) {
    return Card(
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
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _chip(
                  Icons.location_on,
                  job.location.isNotEmpty ? job.location : 'Remote',
                  theme,
                ),
                _chip(Icons.work, job.category.toUpperCase(), theme),
                if (job.salary.isNotEmpty)
                  _chip(Icons.attach_money, job.salary, theme),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              job.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 120,
                  height: 42,
                  child: ElevatedButton.icon(
                    onPressed: user == null
                        ? null
                        : () async {
                            final applied = await showDialog<bool>(
                              context: context,
                              builder: (_) => _ApplyDialog(job: job, user: user),
                            );
                            if (applied == true && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Application submitted!'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.send, size: 16),
                    label: const Text('Apply'),
                  ),
                ),
                Text(
                  _timeAgo(job.createdAt),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(IconData icon, String label, ThemeData theme) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inDays > 30) return '${diff.inDays ~/ 30}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'just now';
  }
}

class _ApplyDialog extends ConsumerStatefulWidget {
  final JobPost job;
  final WeAfricaUser user;
  const _ApplyDialog({required this.job, required this.user});

  @override
  ConsumerState<_ApplyDialog> createState() => _ApplyDialogState();
}

class _ApplyDialogState extends ConsumerState<_ApplyDialog> {
  final _messageCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  bool _isSubmitting = false;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    _phoneCtrl.text = widget.user.phoneNumber;
  }

  @override
  void dispose() {
    _messageCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _isSubmitting = true);
    try {
      final application = await ref.read(jobRepositoryProvider).applyForJob({
        'job_id': widget.job.id,
        'applicant_id': widget.user.uid,
        'applicant_name': widget.user.displayName ?? 'Applicant',
        'email': widget.user.email ?? '',
        'phone_number': _phoneCtrl.text.trim(),
        'message': _messageCtrl.text.trim().isEmpty
            ? 'I am interested in this position.'
            : _messageCtrl.text.trim(),
      });

      final notifications = ref.read(notificationServiceProvider);
      await notifications.applicationReceived(widget.user.uid, widget.job.title);
      if (widget.job.employerId.isNotEmpty) {
        await notifications.newJobApplication(
          widget.job.employerId,
          widget.job.title,
          widget.user.displayName ?? 'Applicant',
          application.id,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to apply: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_prefilled) {
      final seekerAsync = ref.watch(jobSeekerProfileProvider(widget.user.uid));
      seekerAsync.whenData((profile) {
        if (_prefilled) return;
        _prefilled = true;
        if (profile == null) return;
        if (profile.phoneNumber.isNotEmpty) _phoneCtrl.text = profile.phoneNumber;
        if (_messageCtrl.text.isEmpty && profile.headline.isNotEmpty) {
          _messageCtrl.text = "I'm ${profile.headline} and I'm interested in this position.";
        }
      });
    }

    return AlertDialog(
      title: Text('Apply for ${widget.job.title}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone Number'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _messageCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Message to employer',
                hintText: 'Briefly say why you\'re a good fit...',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Submit'),
        ),
      ],
    );
  }
}
