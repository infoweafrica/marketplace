import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/entities/admin_stats.dart';
import '../../../domain/repositories/admin_repository.dart';
import '../../providers/admin_provider.dart';
import '../../providers/seller_provider.dart';
import '../../widgets/admin_action_dialog.dart';
import '../../widgets/seller_widgets.dart';
import 'seller_dialogs.dart';

/// Desktop-style DataTable showing all seller rows.
/// Tapping a row calls [onSelectSeller].
class SellerListTab extends ConsumerWidget {
  final List<AdminUser> sellers;
  final void Function(AdminUser seller) onSelectSeller;

  const SellerListTab({
    super.key,
    required this.sellers,
    required this.onSelectSeller,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (sellers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E5E5)),
        ),
        child: const Center(
          child: Text('No sellers found', style: TextStyle(color: Colors.grey)),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E5E5)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [_buildHeaderBar(), _buildScrollableTable(context, ref)],
        ),
      ),
    );
  }

  Widget _buildHeaderBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.people, color: Colors.white, size: 20),
          const SizedBox(width: 8),
          Text(
            '${sellers.length} Seller${sellers.length == 1 ? '' : 's'} Found',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          const Spacer(),
          Text(
            'Tap row to view profile',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.6),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScrollableTable(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
        headingTextStyle: const TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 12,
          color: Color(0xFF475569),
        ),
        dataTextStyle: const TextStyle(fontSize: 12, color: Color(0xFF1E293B)),
        columnSpacing: 20,
        horizontalMargin: 16,
        columns: const [
          DataColumn(label: Text('Seller')),
          DataColumn(label: Text('Business')),
          DataColumn(label: Text('Phone')),
          DataColumn(label: Text('District')),
          DataColumn(label: Text('Joined')),
          DataColumn(label: Text('Verification')),
          DataColumn(label: Text('Type')),
          DataColumn(label: Text('Products')),
          DataColumn(label: Text('Views')),
          DataColumn(label: Text('Reports')),
          DataColumn(label: Text('Status'), numeric: true),
          DataColumn(label: Text('Actions'), numeric: true),
        ],
        rows: sellers.map((s) => _buildRow(context, ref, s)).toList(),
      ),
    );
  }

  DataRow _buildRow(BuildContext context, WidgetRef ref, AdminUser s) {
    final suspended = s.suspended;
    return DataRow(
      color: WidgetStateProperty.resolveWith<Color?>(
        (states) => suspended ? Colors.red.withValues(alpha: 0.03) : null,
      ),
      onSelectChanged: (_) => onSelectSeller(s),
      cells: [
        // Profile Photo + Name
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: Colors.grey.shade200,
                backgroundImage:
                    s.profilePhotoUrl != null && s.profilePhotoUrl!.isNotEmpty
                    ? NetworkImage(s.profilePhotoUrl!)
                    : null,
                child: s.profilePhotoUrl == null || s.profilePhotoUrl!.isEmpty
                    ? Text(
                        (_sellerName(s))[0].toUpperCase(),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _sellerName(s),
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    decoration: suspended ? TextDecoration.lineThrough : null,
                    color: suspended ? Colors.grey : null,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Business Name
        DataCell(
          Text(
            s.businessName ?? '—',
            style: TextStyle(
              color: s.businessName != null ? null : Colors.grey,
            ),
          ),
        ),

        // Phone
        DataCell(Text(s.phoneNumber.isNotEmpty ? s.phoneNumber : '—')),

        // District
        DataCell(Text(s.district ?? '—')),

        // Joined Date
        DataCell(Text(_fmtDate(s.createdAt))),

        // Verification Status
        DataCell(_verificationChip(s)),

        // Seller Type
        DataCell(_typeChip(s)),

        // Products Count
        DataCell(
          Text(
            s.productsCount.toString(),
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),

        // Views
        DataCell(Text(_fmtNum(s.totalViews))),

        // Reports
        DataCell(_reportsCell(s)),

        // Account Status
        DataCell(_accountStatusChip(s)),

        // Actions
        DataCell(_actionsMenu(context, ref, s)),
      ],
    );
  }

  Widget _actionsMenu(BuildContext context, WidgetRef ref, AdminUser s) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_horiz),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 0, minHeight: 0),
      onSelected: (act) => _handleAction(context, ref, act, s),
      itemBuilder: (_) => _actionItems(s),
    );
  }

  List<PopupMenuItem<String>> _actionItems(AdminUser s) {
    return [
      _pItem('view', 'View Profile', Icons.visibility, Colors.blue),
      if (!s.isVerifiedSeller)
        _pItem('verify', 'Verify Seller', Icons.verified, Colors.green),
      if (s.isVerifiedSeller && s.kycStatus == 'pending')
        _pItem(
          'reject_verification',
          'Reject Verification',
          Icons.cancel,
          Colors.red,
        ),
      if (!s.suspended)
        _pItem('suspend', 'Suspend', Icons.block, Colors.orange)
      else
        _pItem('unsuspend', 'Unsuspend', Icons.lock_open, Colors.green),
      _pItem(
        'view_products',
        'View Products',
        Icons.inventory,
        const Color(0xFF6366F1),
      ),
      _pItem(
        'view_reports',
        'View Reports',
        Icons.flag,
        const Color(0xFFF97316),
      ),
      _pItem(
        'contact',
        'Contact Seller',
        Icons.message,
        const Color(0xFF06B6D4),
      ),
      _pItem('delete', 'Delete Seller', Icons.delete, Colors.red),
    ];
  }

  PopupMenuItem<String> _pItem(
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    WidgetRef ref,
    String act,
    AdminUser s,
  ) async {
    final repo = ref.read(adminRepositoryProvider);
    switch (act) {
      case 'view':
        onSelectSeller(s);
        break;
      case 'verify':
        await repo.verifySeller(s.id);
        _audit(repo, 'verify_seller', s.id, 'Verification approved');
        break;
      case 'reject_verification':
        if (context.mounted) {
          await showRejectVerificationDialog(context, ref, s);
        }
        return;
      case 'suspend':
        if (context.mounted) {
          await showSuspendSellerDialog(context, ref, s);
        }
        return;
      case 'unsuspend':
        final ok = await showConfirmDialog(
          context,
          title: 'Unsuspend Seller',
          message: 'Restore ${_sellerName(s)} to active status?',
          icon: Icons.lock_open,
          iconColor: Colors.green,
          confirmLabel: 'Unsuspend',
        );
        if (ok == true) {
          await repo.unsuspendUser(s.id);
          _audit(repo, 'unsuspend_seller', s.id, '');
        }
        break;
      case 'view_products':
        break;
      case 'view_reports':
        onSelectSeller(s);
        break;
      case 'contact':
        if (context.mounted) {
          await showContactSellerDialog(context, ref, s);
        }
        return;
      case 'delete':
        final ok = await showConfirmDialog(
          context,
          title: 'Delete Seller',
          message:
              'Permanently delete ${_sellerName(s)}? This cannot be undone.',
          icon: Icons.delete,
          iconColor: Colors.red,
          confirmLabel: 'Delete Seller',
          isDestructive: true,
        );
        if (ok == true) {
          _audit(repo, 'delete_seller', s.id, 'Seller deleted');
        }
        break;
    }
    ref.invalidate(filteredSellersProvider);
    ref.invalidate(adminSellersProvider);
  }

  // ── Cell Builders ──

  Widget _verificationChip(AdminUser s) {
    if (s.suspended) {
      return const StatusChip(label: 'Suspended', color: Colors.red);
    }
    if (s.isVerifiedSeller) {
      return const StatusChip(label: 'Verified', color: Colors.green);
    }
    if (s.kycStatus == 'pending') {
      return const StatusChip(label: 'KYC Pending', color: Colors.orange);
    }
    return const StatusChip(label: 'Unverified', color: Colors.grey);
  }

  Widget _typeChip(AdminUser s) {
    final isBiz = s.sellerType == 'business';
    return StatusChip(
      label: isBiz ? 'Business' : 'Individual',
      color: isBiz ? const Color(0xFF8B5CF6) : const Color(0xFF06B6D4),
    );
  }

  Widget _reportsCell(AdminUser s) {
    final total =
        s.scamReports +
        s.counterfeitReports +
        s.abuseReports +
        s.spamReports +
        s.fraudReports;
    if (total == 0) {
      return const Text('None', style: TextStyle(color: Colors.grey));
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$total',
        style: const TextStyle(
          color: Colors.red,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _accountStatusChip(AdminUser s) {
    if (s.suspended) {
      return const StatusChip(label: 'Suspended', color: Colors.red);
    }
    if (s.productsCount > 0) {
      return const StatusChip(label: 'Active', color: Colors.green);
    }
    return const StatusChip(label: 'Inactive', color: Colors.grey);
  }

  // ── Helpers ──

  String _sellerName(AdminUser s) =>
      s.displayName ??
      s.businessName ??
      (s.phoneNumber.isNotEmpty ? s.phoneNumber : 'Unknown');

  String _fmtDate(DateTime dt) => '${dt.day}/${dt.month}/${dt.year}';

  String _fmtNum(int n) {
    if (n >= 1000000) return '${(n / 1000000).toStringAsFixed(1)}M';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return n.toString();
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
