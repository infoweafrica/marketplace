import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/admin_stats.dart';
import '../../../../domain/repositories/admin_repository.dart';
import '../../../providers/admin_provider.dart';
import '../../../providers/seller_provider.dart';
import '../../../widgets/seller_widgets.dart';
import '../seller_dialogs.dart';

class TabVerification extends ConsumerWidget {
  final AdminUser seller;
  const TabVerification({super.key, required this.seller});

  static String _name(AdminUser s) =>
      s.displayName ??
      s.businessName ??
      (s.phoneNumber.isNotEmpty ? s.phoneNumber : 'Unknown');

  Color _vc(AdminUser s) {
    if (s.suspended) return Colors.red;
    if (s.isVerifiedSeller) return Colors.green;
    if (s.kycStatus == 'pending') return Colors.orange;
    return Colors.grey;
  }

  IconData _vi(AdminUser s) {
    if (s.suspended) return Icons.block;
    if (s.isVerifiedSeller) return Icons.verified;
    if (s.kycStatus == 'pending') return Icons.pending_actions;
    return Icons.warning_amber;
  }

  String _vl(AdminUser s) {
    if (s.suspended) return 'SUSPENDED';
    if (s.isVerifiedSeller) return 'VERIFIED';
    if (s.kycStatus == 'pending') return 'PENDING VERIFICATION';
    return 'UNVERIFIED';
  }

  String _fmtDate(DateTime dt) => '${dt.day}/${dt.month}/${dt.year}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = seller;
    final docs = [
      (
        'National ID',
        s.nationalIdUrl,
        Icons.credit_card,
        const Color(0xFF3B82F6),
      ),
      ('Passport', s.passportUrl, Icons.flight, const Color(0xFF8B5CF6)),
      (
        'Driving Licence',
        s.drivingLicenceUrl,
        Icons.directions_car,
        const Color(0xFFF59E0B),
      ),
      (
        'Business Registration',
        s.businessRegistrationUrl,
        Icons.description,
        const Color(0xFF22C55E),
      ),
      (
        'Tax Certificate',
        s.taxCertificateUrl,
        Icons.receipt_long,
        const Color(0xFF06B6D4),
      ),
      (
        'Proof of Address',
        s.proofOfAddressUrl,
        Icons.home,
        const Color(0xFFEC4899),
      ),
      (
        'Selfie Verification',
        s.selfieVerificationUrl,
        Icons.face,
        const Color(0xFF6366F1),
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _vc(s).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _vc(s).withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              Icon(_vi(s), color: _vc(s), size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _vl(s),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _vc(s),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'KYC: ${s.kycStatus} | Level: ${s.verificationLevel}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                    if (s.verifiedAt != null)
                      Text(
                        'Verified: ${_fmtDate(s.verifiedAt!)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade500,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DataCard(
          title: 'Admin Actions',
          children: [
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionButton(
                  label: 'Approve',
                  icon: Icons.check_circle,
                  color: Colors.green,
                  onPressed: () async {
                    final r = ref.read(adminRepositoryProvider);
                    await r.verifySeller(s.id);
                    _audit(r, 'approve_verification', s.id, '');
                    ref.invalidate(filteredSellersProvider);
                  },
                ),
                ActionButton(
                  label: 'Reject',
                  icon: Icons.cancel,
                  color: Colors.red,
                  outlined: true,
                  onPressed: () =>
                      showRejectVerificationDialog(context, ref, s),
                ),
                ActionButton(
                  label: 'Request Resubmission',
                  icon: Icons.refresh,
                  color: Colors.orange,
                  outlined: true,
                  onPressed: () =>
                      showRequestResubmissionDialog(context, ref, s),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        DataCard(
          title: 'Verification Documents',
          children: docs.map((d) {
            final (label, url, icon, color) = d;
            return VerificationDocumentTile(
              label: label,
              url: url,
              icon: icon,
              color: color,
              onTap: url != null && url.isNotEmpty
                  ? () => showImagePreview(context, url, label)
                  : null,
            );
          }).toList(),
        ),
      ],
    );
  }

  void _audit(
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
        category: 'seller',
      );
    } catch (_) {}
  }
}
