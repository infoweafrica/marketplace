import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/theme.dart';

import '../../../domain/entities/admin_stats.dart';
import '../../../domain/repositories/admin_repository.dart';
import '../../providers/admin_provider.dart';
import '../../providers/seller_provider.dart';
import '../../widgets/admin_action_dialog.dart';
import 'profile_tabs/tab_overview.dart';
import 'profile_tabs/tab_verification.dart';
import 'profile_tabs/tab_products.dart';
import 'profile_tabs/tab_performance.dart';
import 'profile_tabs/tab_reports.dart';
import 'profile_tabs/tab_wallet.dart';
import 'profile_tabs/tab_subscription.dart';
import 'profile_tabs/tab_analytics.dart';
import 'profile_tabs/tab_communication.dart';
import 'profile_tabs/tab_audit_logs.dart';

enum ProfileTab {
  overview,
  verification,
  products,
  performance,
  reports,
  wallet,
  subscription,
  analytics,
  communication,
  auditLogs,
}

/// Full-screen seller profile with horizontal tab bar and 10 tab views.
class SellerProfileScreen extends ConsumerStatefulWidget {
  final AdminUser seller;
  final VoidCallback onBack;

  const SellerProfileScreen({
    super.key,
    required this.seller,
    required this.onBack,
  });

  @override
  ConsumerState<SellerProfileScreen> createState() =>
      _SellerProfileScreenState();
}

class _SellerProfileScreenState extends ConsumerState<SellerProfileScreen> {
  ProfileTab _activeTab = ProfileTab.overview;

  AdminUser get _s => widget.seller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: widget.onBack,
        ),
        title: Text(
          _sellerName(_s),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(filteredSellersProvider),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (act) => _handleAction(act),
            itemBuilder: (_) => _actionItems(),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTabs(),
          const Divider(height: 1),
          Expanded(child: _buildTabContent()),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    final tabs = ProfileTab.values;
    return Container(
      color: Colors.white,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          children: tabs.map((t) {
            final isActive = _activeTab == t;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: ChoiceChip(
                label: Text(
                  _tabLabel(t),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isActive ? Colors.white : Colors.grey.shade700,
                  ),
                ),
                selected: isActive,
                onSelected: (_) => setState(() => _activeTab = t),
                selectedColor: WeAfricaTheme.accent,
                backgroundColor: Colors.white,
                side: BorderSide(
                  color: isActive ? WeAfricaTheme.accent : Colors.grey.shade200,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                visualDensity: VisualDensity.compact,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: switch (_activeTab) {
        ProfileTab.overview => TabOverview(seller: _s, onBack: widget.onBack),
        ProfileTab.verification => TabVerification(seller: _s),
        ProfileTab.products => TabProducts(seller: _s),
        ProfileTab.performance => TabPerformance(seller: _s),
        ProfileTab.reports => TabReports(seller: _s),
        ProfileTab.wallet => TabWallet(seller: _s),
        ProfileTab.subscription => TabSubscription(seller: _s),
        ProfileTab.analytics => TabAnalytics(seller: _s),
        ProfileTab.communication => TabCommunication(seller: _s),
        ProfileTab.auditLogs => TabAuditLogs(seller: _s),
      },
    );
  }

  // ── Actions ──

  List<PopupMenuItem<String>> _actionItems() {
    return [
      _pItem('verify', 'Verify Seller', Icons.verified, Colors.green),
      if (_s.isVerifiedSeller && _s.kycStatus == 'pending')
        _pItem(
          'reject_verification',
          'Reject Verification',
          Icons.cancel,
          Colors.red,
        ),
      if (!_s.suspended)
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

  Future<void> _handleAction(String act) async {
    final repo = ref.read(adminRepositoryProvider);
    switch (act) {
      case 'verify':
        await repo.verifySeller(_s.id);
        _audit(repo, 'verify_seller', _s.id, '');
        break;
      case 'suspend':
        // handled via dialog from tabs
        break;
      case 'unsuspend':
        final ok = await showConfirmDialog(
          context,
          title: 'Unsuspend Seller',
          message: 'Restore ${_sellerName(_s)} to active status?',
          icon: Icons.lock_open,
          iconColor: Colors.green,
          confirmLabel: 'Unsuspend',
        );
        if (ok == true) {
          await repo.unsuspendUser(_s.id);
          _audit(repo, 'unsuspend_seller', _s.id, '');
        }
        break;
      case 'delete':
        final ok = await showConfirmDialog(
          context,
          title: 'Delete Seller',
          message:
              'Permanently delete ${_sellerName(_s)}? This cannot be undone.',
          icon: Icons.delete,
          iconColor: Colors.red,
          confirmLabel: 'Delete Seller',
          isDestructive: true,
        );
        if (ok == true) {
          _audit(repo, 'delete_seller', _s.id, 'Seller deleted');
        }
        break;
    }
    ref.invalidate(filteredSellersProvider);
    ref.invalidate(adminSellersProvider);
  }

  // ── Helpers ──

  String _tabLabel(ProfileTab t) => switch (t) {
    ProfileTab.overview => 'Overview',
    ProfileTab.verification => 'Verification',
    ProfileTab.products => 'Products',
    ProfileTab.performance => 'Performance',
    ProfileTab.reports => 'Reports',
    ProfileTab.wallet => 'Wallet',
    ProfileTab.subscription => 'Subscription',
    ProfileTab.analytics => 'Analytics',
    ProfileTab.communication => 'Communication',
    ProfileTab.auditLogs => 'Audit Logs',
  };

  String _sellerName(AdminUser s) =>
      s.displayName ?? s.businessName ?? s.phoneNumber ?? 'Unknown';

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
