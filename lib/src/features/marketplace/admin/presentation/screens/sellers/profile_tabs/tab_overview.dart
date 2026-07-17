import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/entities/admin_stats.dart';
import '../../../../domain/repositories/admin_repository.dart';
import '../../../providers/admin_provider.dart';
import '../../../providers/seller_provider.dart';
import '../../../widgets/seller_widgets.dart';

class TabOverview extends ConsumerWidget {
  final AdminUser seller;
  final VoidCallback onBack;

  const TabOverview({super.key, required this.seller, required this.onBack});

  static String _name(AdminUser s) =>
      s.displayName ??
      s.businessName ??
      (s.phoneNumber.isNotEmpty ? s.phoneNumber : 'Unknown');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = seller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Profile Header Card
        Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.grey.shade200,
                  backgroundImage:
                      s.profilePhotoUrl != null && s.profilePhotoUrl!.isNotEmpty
                      ? NetworkImage(s.profilePhotoUrl!)
                      : null,
                  child: s.profilePhotoUrl == null || s.profilePhotoUrl!.isEmpty
                      ? Text(
                          _name(s)[0].toUpperCase(),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFF59E0B),
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _name(s),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (s.businessName != null)
                        Text(
                          s.businessName!,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (s.isVerifiedSeller)
                            const StatusChip(
                              label: 'Verified',
                              color: Colors.green,
                            ),
                          if (!s.isVerifiedSeller)
                            const StatusChip(
                              label: 'Unverified',
                              color: Colors.grey,
                            ),
                          if (s.suspended)
                            const StatusChip(
                              label: 'Suspended',
                              color: Colors.red,
                            ),
                          if (!s.suspended && s.productsCount > 0)
                            const StatusChip(
                              label: 'Active',
                              color: Colors.green,
                            ),
                          PlanBadge(plan: s.subscriptionPlan),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Info Grid
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: DataCard(
                title: 'Contact Information',
                children: [
                  MetricRow(
                    label: 'Phone',
                    value: s.phoneNumber.isNotEmpty ? s.phoneNumber : 'N/A',
                  ),
                  MetricRow(label: 'Email', value: s.email ?? 'N/A'),
                  MetricRow(label: 'District', value: s.district ?? 'N/A'),
                  MetricRow(
                    label: 'Address',
                    value: s.businessAddress ?? 'N/A',
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DataCard(
                title: 'Account Information',
                children: [
                  MetricRow(
                    label: 'Joined Date',
                    value:
                        '${seller.createdAt.day}/${seller.createdAt.month}/${seller.createdAt.year}',
                  ),
                  MetricRow(
                    label: 'Last Active',
                    value: seller.lastActiveAt != null
                        ? '${seller.lastActiveAt!.day}/${seller.lastActiveAt!.month}/${seller.lastActiveAt!.year}'
                        : 'N/A',
                  ),
                  MetricRow(
                    label: 'Account Status',
                    value: s.suspended
                        ? 'Suspended'
                        : (s.productsCount > 0 ? 'Active' : 'Inactive'),
                    valueColor: s.suspended
                        ? Colors.red
                        : (s.productsCount > 0 ? Colors.green : Colors.grey),
                  ),
                  MetricRow(
                    label: 'Verification',
                    value: s.isVerifiedSeller
                        ? 'Verified'
                        : (s.kycStatus == 'pending'
                              ? 'KYC Pending'
                              : 'Unverified'),
                    valueColor: s.isVerifiedSeller
                        ? Colors.green
                        : (s.kycStatus == 'pending'
                              ? Colors.orange
                              : Colors.grey),
                  ),
                  MetricRow(
                    label: 'Seller Type',
                    value: s.sellerType == 'business'
                        ? 'Business'
                        : 'Individual',
                  ),
                  MetricRow(
                    label: 'Subscription',
                    value: _fmtPlan(s.subscriptionPlan),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Quick Actions
        DataCard(
          title: 'Quick Actions',
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (!s.isVerifiedSeller)
                  ActionButton(
                    label: 'Verify Seller',
                    icon: Icons.verified,
                    color: Colors.green,
                    onPressed: () async {
                      final r = ref.read(adminRepositoryProvider);
                      await r.verifySeller(s.id);
                      _audit(r, 'verify_seller', s.id, '');
                      ref.invalidate(filteredSellersProvider);
                    },
                  ),
                if (!s.suspended)
                  ActionButton(
                    label: 'Suspend',
                    icon: Icons.block,
                    color: Colors.orange,
                    outlined: true,
                    onPressed: () {},
                  )
                else
                  ActionButton(
                    label: 'Unsuspend',
                    icon: Icons.lock_open,
                    color: Colors.green,
                    onPressed: () async {
                      final r = ref.read(adminRepositoryProvider);
                      await r.unsuspendUser(s.id);
                      ref.invalidate(filteredSellersProvider);
                    },
                  ),
                ActionButton(
                  label: 'Contact',
                  icon: Icons.message,
                  color: const Color(0xFF06B6D4),
                  outlined: true,
                  onPressed: () {},
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  String _fmtPlan(String plan) =>
      plan.isEmpty ? 'Basic' : '${plan[0].toUpperCase()}${plan.substring(1)}';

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
