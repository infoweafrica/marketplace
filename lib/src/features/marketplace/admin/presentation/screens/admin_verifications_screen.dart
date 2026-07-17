import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/constants/secrets.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';
import '../widgets/admin_action_dialog.dart';

/// The 'verification-documents' Storage bucket is private (unlike
/// avatars/products) since it holds government ID scans and business
/// registration documents — so fetching an object back requires the
/// caller's own bearer token, not just the public URL. This resolves the
/// admin's current Firebase ID token once so Image.network calls below can
/// attach it.
final _verificationImageHeadersProvider =
    FutureProvider.autoDispose<Map<String, String>>((ref) async {
  final token = await FirebaseAuth.instance.currentUser?.getIdToken();
  return {
    'apikey': Secrets.supabaseAnonKey,
    'Authorization': 'Bearer ${token ?? Secrets.supabaseAnonKey}',
  };
});

/// Verifications list + detail + actions screen
class AdminVerificationsScreen extends ConsumerStatefulWidget {
  const AdminVerificationsScreen({super.key});
  @override
  ConsumerState<AdminVerificationsScreen> createState() =>
      _AdminVerificationsScreenState();
}

class _AdminVerificationsScreenState
    extends ConsumerState<AdminVerificationsScreen> {
  String _filter = 'all'; // all, pending, verified, rejected, under_review
  String _search = '';
  Map<String, dynamic>? _selectedVerification;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_selectedVerification != null) return _buildDetailView(theme);
    return _buildListView(theme);
  }

  Widget _buildListView(ThemeData theme) {
    final async = ref.watch(adminIdentityVerificationsProvider);
    return async.when(
      data: (items) {
        var filtered = items.where((v) {
          final st = v['verification_status'] as String? ?? 'pending';
          if (_filter != 'all' && st != _filter) return false;
          if (_search.isNotEmpty) {
            final uid = (v['user_id'] as String? ?? '').toLowerCase();
            final type = (v['verification_type'] as String? ?? '')
                .toLowerCase();
            final q = _search.toLowerCase();
            if (!uid.contains(q) && !type.contains(q)) return false;
          }
          return true;
        }).toList();

        return Scaffold(
          appBar: AppBar(
            leading: BackButton(),
            title: const Text('Identity Verifications'),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () =>
                    ref.invalidate(adminIdentityVerificationsProvider),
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
                          'No verifications found',
                          style: theme.textTheme.bodyLarge,
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final v = filtered[i];
                          final st =
                              v['verification_status'] as String? ?? 'pending';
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
                              v['user_id'] as String? ?? 'Unknown User',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${v['verification_type'] ?? 'ID'} · ${v['government_id_type'] ?? ''}',
                                ),
                                Row(
                                  children: [
                                    if (v['face_match_score'] != null) ...[
                                      const Icon(
                                        Icons.face,
                                        size: 14,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Face: ${v['face_match_score']}% ',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ],
                                    if (v['liveness_score'] != null) ...[
                                      const Icon(
                                        Icons.camera_alt,
                                        size: 14,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Liveness: ${v['liveness_score']}%',
                                        style: const TextStyle(fontSize: 11),
                                      ),
                                    ],
                                  ],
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
                            onTap: () =>
                                setState(() => _selectedVerification = v),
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
            const SizedBox(height: 12),
            Text('Error: $e'),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () =>
                  ref.invalidate(adminIdentityVerificationsProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search by user or type...',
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
                label: Text('All', style: TextStyle(fontSize: 12)),
              ),
              ButtonSegment(
                value: 'pending',
                label: Text('Pending', style: TextStyle(fontSize: 12)),
              ),
              ButtonSegment(
                value: 'verified',
                label: Text('Verified', style: TextStyle(fontSize: 12)),
              ),
              ButtonSegment(
                value: 'rejected',
                label: Text('Rejected', style: TextStyle(fontSize: 12)),
              ),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
            style: ButtonStyle(visualDensity: VisualDensity.compact),
          ),
        ],
      ),
    );
  }

  // ─── Detail View ───
  Widget _buildDetailView(ThemeData theme) {
    final v = _selectedVerification!;
    final st = v['verification_status'] as String? ?? 'pending';
    // These are the real columns identity_verifications rows are written to
    // (see id_verification_screen.dart / business_verification_screen.dart) —
    // government_id_url/selfie_url/document_urls never existed on the table.
    final imageUrls = <String>[];
    for (final key in [
      'government_id_front_url',
      'government_id_back_url',
      'selfie_photo_url',
      'business_document_url',
    ]) {
      final val = v[key];
      if (val is String && val.isNotEmpty) imageUrls.add(val);
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => setState(() => _selectedVerification = null),
        ),
        title: Text('Verification: ${v['user_id'] ?? 'Unknown'}'),
        actions: [
          if (st != 'verified')
            IconButton(
              icon: const Icon(Icons.check_circle, color: Colors.green),
              tooltip: 'Approve',
              onPressed: () => _showApproveDialog(),
            ),
          if (st != 'rejected')
            IconButton(
              icon: const Icon(Icons.cancel, color: Colors.red),
              tooltip: 'Reject',
              onPressed: () => _showRejectDialog(),
            ),
          if (st == 'pending')
            IconButton(
              icon: const Icon(Icons.info_outline, color: Colors.orange),
              tooltip: 'Request More Info',
              onPressed: () => _showRequestInfoDialog(),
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
                color: _statusColor(st).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _statusColor(st).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(_statusIcon(st), color: _statusColor(st), size: 32),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Status: ${st.replaceAll('_', ' ').toUpperCase()}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: _statusColor(st),
                        ),
                      ),
                      if (v['verified_at'] != null)
                        Text(
                          'Verified at: ${_fmt(v['verified_at'])}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Profile & Contact
            AdminDetailCard(
              title: 'User Profile & Contact',
              items: [
                if (v['photo_url'] != null)
                  AdminDetailItem(
                    label: 'Profile Photo',
                    value: '',
                    trailing: CircleAvatar(
                      radius: 30,
                      backgroundImage: NetworkImage(v['photo_url'] as String),
                    ),
                  ),
                AdminDetailItem(
                  label: 'User ID',
                  value: v['user_id']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Full Name on ID',
                  value:
                      v['full_name']?.toString() ??
                      (v['display_name']?.toString() ?? 'N/A'),
                  highlight: true,
                ),
                AdminDetailItem(
                  label: 'Phone Number',
                  value:
                      v['phone_number']?.toString() ??
                      v['user_id']?.toString() ??
                      'N/A',
                ),
                AdminDetailItem(
                  label: 'Email',
                  value: v['email']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Country/City',
                  value:
                      '${v['country_code']?.toString() ?? ''} ${v['city']?.toString() ?? ''}'
                          .trim()
                          .isEmpty
                      ? 'N/A'
                      : '${v['country_code']?.toString() ?? ''} ${v['city']?.toString() ?? ''}'
                            .trim(),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Identity & Document
            AdminDetailCard(
              title: 'Identity Document',
              items: [
                AdminDetailItem(
                  label: 'Verification Type',
                  value: (v['verification_type'] as String? ?? 'identity')
                      .replaceAll('_', ' '),
                ),
                AdminDetailItem(
                  label: 'Government ID Type',
                  value: v['government_id_type']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'ID Number',
                  value: v['government_id_number']?.toString() ?? 'N/A',
                  highlight: true,
                ),
                AdminDetailItem(
                  label: 'Date of Birth',
                  value: v['date_of_birth']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Nationality',
                  value: v['nationality']?.toString() ?? 'N/A',
                ),
                AdminDetailItem(
                  label: 'Document Expiry',
                  value:
                      v['document_expiry_date']?.toString() ??
                      v['id_expiry_date']?.toString() ??
                      'N/A',
                  warning: v['document_expiry_date'] != null,
                ),
                AdminDetailItem(
                  label: 'Risk Level',
                  value: (v['risk_level'] as String? ?? 'medium').toUpperCase(),
                  highlight: v['risk_level'] == 'low',
                  warning:
                      v['risk_level'] == 'high' ||
                      v['risk_level'] == 'critical',
                ),
              ],
            ),
            const SizedBox(height: 12),

            if ((v['verification_type'] as String?) == 'business') ...[
              AdminDetailCard(
                title: 'Business Details',
                items: [
                  AdminDetailItem(
                    label: 'Business Name',
                    value: v['business_name']?.toString() ?? 'N/A',
                    highlight: true,
                  ),
                  AdminDetailItem(
                    label: 'Business Location',
                    value: v['business_location']?.toString() ?? 'N/A',
                  ),
                  AdminDetailItem(
                    label: 'Registration Number',
                    value:
                        v['business_registration_number']?.toString() ??
                        'N/A',
                    highlight: true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // Biometric Scores
            AdminDetailCard(
              title: 'Biometric Verification',
              items: [
                AdminDetailItem(
                  label: 'Face Match Score',
                  value: v['face_match_score'] != null
                      ? '${v['face_match_score']}%'
                      : 'N/A',
                  highlight:
                      ((v['face_match_score'] as num?)?.toDouble() ?? 0) >= 80,
                ),
                AdminDetailItem(
                  label: 'Liveness Score',
                  value: v['liveness_score'] != null
                      ? '${v['liveness_score']}%'
                      : 'N/A',
                  highlight:
                      ((v['liveness_score'] as num?)?.toDouble() ?? 0) >= 80,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Document Images
            if (imageUrls.isNotEmpty) ...[
              AdminDetailCard(title: 'Documents & Images', items: []),
              const SizedBox(height: 8),
              Consumer(
                builder: (context, ref, _) {
                  final headers = ref
                      .watch(_verificationImageHeadersProvider)
                      .valueOrNull;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: imageUrls
                        .map(
                          (url) => GestureDetector(
                            onTap: () => _showImagePreview(url),
                            child: Container(
                              width: 120,
                              height: 120,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  url,
                                  headers: headers,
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
                        )
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],

            // Admin Notes
            if (v['review_notes'] != null) ...[
              AdminDetailCard(
                title: 'Review Notes',
                items: [
                  AdminDetailItem(
                    label: 'Notes',
                    value: v['review_notes']?.toString() ?? '',
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (v['rejection_reason'] != null) ...[
              AdminDetailCard(
                title: 'Rejection Reason',
                items: [
                  AdminDetailItem(
                    label: 'Reason',
                    value: v['rejection_reason']?.toString() ?? '',
                    highlight: false,
                    warning: true,
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],

            // Admin Decision History
            AdminDetailCard(
              title: 'Admin Decision History',
              items: [
                AdminDetailItem(
                  label: 'Submitted',
                  value: _fmt(v['created_at']),
                ),
                if (v['reviewed_at'] != null)
                  AdminDetailItem(
                    label: 'First Review',
                    value: _fmt(v['reviewed_at']),
                  ),
                if (v['verified_at'] != null)
                  AdminDetailItem(
                    label: 'Approved',
                    value: _fmt(v['verified_at']),
                    highlight: true,
                  ),
                if (v['rejected_at'] != null)
                  AdminDetailItem(
                    label: 'Rejected',
                    value: _fmt(v['rejected_at']),
                    warning: true,
                  ),
                if (v['previous_review_count'] != null)
                  AdminDetailItem(
                    label: 'Total Reviews',
                    value: '${v['previous_review_count']}',
                  ),
                if (v['review_admin'] != null)
                  AdminDetailItem(
                    label: 'Reviewed By',
                    value: v['review_admin'].toString(),
                  ),
              ],
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: st != 'verified'
                        ? () => _showApproveDialog()
                        : null,
                    icon: const Icon(Icons.check_circle, color: Colors.green),
                    label: const Text('Approve Verification'),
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
                    onPressed: st != 'rejected'
                        ? () => _showRejectDialog()
                        : null,
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    label: const Text('Reject Verification'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade50,
                      foregroundColor: Colors.red.shade800,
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

  // ─── Dialogs ───
  void _showApproveDialog() {
    final notesCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Approve Verification',
        icon: Icons.check_circle,
        iconColor: Colors.green,
        confirmLabel: 'Approve',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.approveVerification(
            _selectedVerification!['id'] as String,
            notesCtrl.text,
            userId: _selectedVerification!['user_id'] as String? ?? '',
            verificationType: _selectedVerification!['verification_type'] as String? ?? 'identity',
          );
          await _recordAudit(
            repo,
            'approve_verification',
            _selectedVerification!['user_id'] as String? ?? '',
            notesCtrl.text,
          );
          ref.invalidate(adminIdentityVerificationsProvider);
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedVerification = null);
        },
        children: [
          TextField(
            controller: notesCtrl,
            decoration: const InputDecoration(
              labelText: 'Admin Notes',
              hintText: 'All documents verified',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  void _showRejectDialog() {
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Reject Verification',
        icon: Icons.cancel,
        iconColor: Colors.red,
        confirmLabel: 'Reject',
        isDestructive: true,
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.rejectVerification(
            _selectedVerification!['id'] as String,
            reasonCtrl.text,
          );
          await _recordAudit(
            repo,
            'reject_verification',
            _selectedVerification!['user_id'] as String? ?? '',
            reasonCtrl.text,
          );
          ref.invalidate(adminIdentityVerificationsProvider);
          if (ctx.mounted) Navigator.pop(ctx);
          setState(() => _selectedVerification = null);
        },
        children: [
          TextField(
            controller: reasonCtrl,
            decoration: const InputDecoration(
              labelText: 'Rejection Reason',
              hintText: 'Documents unclear or invalid',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  void _showRequestInfoDialog() {
    final msgCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AdminActionDialog(
        title: 'Request More Information',
        icon: Icons.info_outline,
        iconColor: Colors.orange,
        confirmLabel: 'Send Request',
        onConfirm: () async {
          final repo = ref.read(adminRepositoryProvider);
          await repo.sendAdminNotification(
            userId: _selectedVerification!['user_id'] as String?,
            title: 'Verification Update',
            body: msgCtrl.text,
            type: 'action_required',
            category: 'verification',
          );
          await _recordAudit(
            repo,
            'request_info_verification',
            _selectedVerification!['user_id'] as String? ?? '',
            msgCtrl.text,
          );
          if (ctx.mounted) Navigator.pop(ctx);
        },
        children: [
          Text(
            'Send a notification to the user requesting additional documents or clarification.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: msgCtrl,
            decoration: const InputDecoration(
              labelText: 'Message to User',
              hintText: 'Please provide a clearer photo of your ID',
              border: OutlineInputBorder(),
            ),
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  void _showImagePreview(String url) {
    final headers = ref.read(_verificationImageHeadersProvider).valueOrNull;
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              title: const Text('Document Preview'),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  headers: headers,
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

  Future<void> _recordAudit(
    AdminRepository repo,
    String action,
    String entityId,
    String notes,
  ) async {
    try {
      // Record to audit log via the payment audit log table pattern
      await repo.sendAdminNotification(
        userId: null,
        title: 'AUDIT: $action',
        body: 'Entity: $entityId, Notes: $notes',
        type: 'audit',
        category: 'verification',
      );
    } catch (_) {}
  }

  // ─── Helpers ───
  Color _statusColor(String st) => switch (st) {
    'verified' => Colors.green,
    'rejected' => Colors.red,
    'under_review' => Colors.orange,
    _ => Colors.grey,
  };

  IconData _statusIcon(String st) => switch (st) {
    'verified' => Icons.verified_user,
    'rejected' => Icons.gpp_bad,
    'under_review' => Icons.visibility,
    _ => Icons.pending,
  };

  Widget _buildStatusChip(String st) {
    final (label, color) = switch (st) {
      'verified' => ('Verified', Colors.green),
      'rejected' => ('Rejected', Colors.red),
      'under_review' => ('Reviewing', Colors.orange),
      _ => ('Pending', Colors.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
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
