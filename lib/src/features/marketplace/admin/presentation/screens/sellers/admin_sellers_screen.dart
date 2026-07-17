import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/theme.dart';

import '../../../domain/entities/admin_stats.dart';
import '../../providers/admin_provider.dart';
import '../../providers/seller_provider.dart';
import '../../widgets/seller_widgets.dart';
import 'seller_list_tab.dart';
import 'seller_profile_screen.dart';

enum SellerTab {
  all,
  verified,
  pending,
  suspended,
  business,
  individual,
  top,
  reported,
}

/// Main Sellers Management screen — shows statistics, search, filter tabs, and a
/// desktop-style DataTable. Tapping a row opens the full seller profile.
class AdminSellersScreen extends ConsumerStatefulWidget {
  const AdminSellersScreen({super.key});
  @override
  ConsumerState<AdminSellersScreen> createState() => _AdminSellersScreenState();
}

class _AdminSellersScreenState extends ConsumerState<AdminSellersScreen> {
  SellerTab _activeTab = SellerTab.all;
  AdminUser? _selectedSeller;

  @override
  Widget build(BuildContext context) {
    if (_selectedSeller != null) {
      return SellerProfileScreen(
        seller: _selectedSeller!,
        onBack: () => setState(() => _selectedSeller = null),
      );
    }
    return _buildListView();
  }

  Widget _buildListView() {
    final stats = ref.watch(sellerStatsProvider);
    final sellersAsync = ref.watch(filteredSellersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(
        title: const Text(
          'Sellers Management',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () {
              ref.invalidate(adminSellersProvider);
              ref.invalidate(filteredSellersProvider);
            },
          ),
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Export Sellers',
            onPressed: _showExportDialog,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(adminSellersProvider);
          ref.invalidate(filteredSellersProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatsGrid(stats),
              const SizedBox(height: 20),
              _buildSearchBar(),
              const SizedBox(height: 12),
              _buildFilterTabs(),
              const SizedBox(height: 16),
              sellersAsync.when(
                data: (sellers) => SellerListTab(
                  sellers: sellers,
                  onSelectSeller: (s) => setState(() => _selectedSeller = s),
                ),
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (e, _) => _buildErrorWidget(e),
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
    );
  }

  // ── Statistics Grid (5×2) ──
  Widget _buildStatsGrid(AdminStats? stats) {
    if (stats == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      );
    }

    final sellers = ref.watch(filteredSellersProvider).valueOrNull ?? [];
    final verifiedCount = sellers.where((s) => s.isVerifiedSeller).length;
    final pendingCount = sellers
        .where((s) => !s.isVerifiedSeller && s.kycStatus == 'pending')
        .length;
    final suspendedCount = sellers.where((s) => s.suspended).length;
    final businessCount = sellers
        .where((s) => s.sellerType == 'business')
        .length;
    final individualCount = sellers
        .where((s) => s.sellerType == 'individual')
        .length;
    final activeCount = sellers
        .where((s) => !s.suspended && s.productsCount > 0)
        .length;
    final topRevenueCount = sellers
        .where((s) => s.totalRevenueGenerated > 1000)
        .length;
    final reportedCount = sellers
        .where(
          (s) =>
              s.scamReports +
                  s.counterfeitReports +
                  s.abuseReports +
                  s.spamReports +
                  s.fraudReports >
              0,
        )
        .length;

    final cards = [
      SellerStatCard(
        label: 'Total Sellers',
        value: sellers.length,
        icon: Icons.store,
        color: const Color(0xFF3B82F6),
      ),
      SellerStatCard(
        label: 'Verified Sellers',
        value: verifiedCount,
        icon: Icons.verified,
        color: const Color(0xFF22C55E),
      ),
      SellerStatCard(
        label: 'Pending Verification',
        value: pendingCount,
        icon: Icons.pending_actions,
        color: const Color(0xFFF59E0B),
      ),
      SellerStatCard(
        label: 'Suspended Sellers',
        value: suspendedCount,
        icon: Icons.block,
        color: const Color(0xFFEF4444),
      ),
      SellerStatCard(
        label: 'Business Sellers',
        value: businessCount,
        icon: Icons.business,
        color: const Color(0xFF8B5CF6),
      ),
      SellerStatCard(
        label: 'Individual Sellers',
        value: individualCount,
        icon: Icons.person,
        color: const Color(0xFF06B6D4),
      ),
      SellerStatCard(
        label: 'Active Sellers',
        value: activeCount,
        icon: Icons.rocket_launch,
        color: const Color(0xFF10B981),
      ),
      SellerStatCard(
        label: 'New This Month',
        value: stats.newSellersThisMonth,
        icon: Icons.person_add,
        color: const Color(0xFF6366F1),
      ),
      SellerStatCard(
        label: 'Top Revenue',
        value: topRevenueCount,
        icon: Icons.trending_up,
        color: const Color(0xFFEC4899),
      ),
      SellerStatCard(
        label: 'Reported Sellers',
        value: reportedCount,
        icon: Icons.flag,
        color: const Color(0xFFF97316),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.6,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: cards.length,
      itemBuilder: (_, i) => cards[i],
    );
  }

  // ── Search Bar ──
  Widget _buildSearchBar() {
    return TextField(
      decoration: InputDecoration(
        hintText: 'Search by name, business, phone, email, or district...',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: IconButton(
          icon: const Icon(Icons.clear, size: 18),
          onPressed: () => ref.read(sellerSearchProvider.notifier).state = '',
        ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade300),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: WeAfricaTheme.accent, width: 1.5),
        ),
      ),
      onChanged: (v) => ref.read(sellerSearchProvider.notifier).state = v,
    );
  }

  // ── Filter Tabs ──
  Widget _buildFilterTabs() {
    final tabs = [
      ('All Sellers', SellerTab.all, Icons.store),
      ('Verified', SellerTab.verified, Icons.verified),
      ('Pending', SellerTab.pending, Icons.pending_actions),
      ('Suspended', SellerTab.suspended, Icons.block),
      ('Business', SellerTab.business, Icons.business),
      ('Individual', SellerTab.individual, Icons.person),
      ('Top Sellers', SellerTab.top, Icons.star),
      ('Reported', SellerTab.reported, Icons.flag),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: tabs.map((t) {
          final (label, tab, icon) = t;
          final isActive = _activeTab == tab;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: isActive ? Colors.white : Colors.grey.shade700,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: TextStyle(
                      color: isActive ? Colors.white : Colors.grey.shade700,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
              selected: isActive,
              onSelected: (_) {
                setState(() {
                  _activeTab = tab;
                  ref.read(sellerFilterProvider.notifier).state = _tabToFilter(
                    tab,
                  );
                });
              },
              selectedColor: WeAfricaTheme.accent,
              backgroundColor: Colors.white,
              side: BorderSide(
                color: isActive ? WeAfricaTheme.accent : Colors.grey.shade300,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            ),
          );
        }).toList(),
      ),
    );
  }

  SellerFilter _tabToFilter(SellerTab tab) => switch (tab) {
    SellerTab.all => SellerFilter.all,
    SellerTab.verified => SellerFilter.verified,
    SellerTab.pending => SellerFilter.pendingVerification,
    SellerTab.suspended => SellerFilter.suspended,
    SellerTab.business => SellerFilter.business,
    SellerTab.individual => SellerFilter.individual,
    SellerTab.top => SellerFilter.topSellers,
    SellerTab.reported => SellerFilter.reportedSellers,
  };

  Widget _buildErrorWidget(Object e) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 8),
            Text('Error: $e', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => ref.invalidate(filteredSellersProvider),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Export Sellers'),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.table_chart),
              title: Text('Export as CSV'),
              dense: true,
            ),
            ListTile(
              leading: Icon(Icons.description),
              title: Text('Export as PDF'),
              dense: true,
            ),
            ListTile(
              leading: Icon(Icons.grid_on),
              title: Text('Export as Excel'),
              dense: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Export'),
          ),
        ],
      ),
    );
  }
}
