import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:weafrica_marketplace/src/core/utils/currency_formatter.dart';
import 'package:weafrica_marketplace/src/shared_widgets/product_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../product/domain/entities/product.dart';
import '../../../product/presentation/providers/nearby_feed_provider.dart';
import '../../../product/presentation/providers/recently_viewed_provider.dart';
import '../../../recommendations/presentation/providers/recommendation_provider.dart';
import '../../../jobs/presentation/providers/job_provider.dart';
import '../../../business/presentation/providers/business_provider.dart';
import '../../../business/domain/entities/business_entities.dart';
import '../../../location/providers/marketplace_location_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../notifications/presentation/providers/notification_provider.dart';
import '../../../ads/banner_ad_widget.dart';
import '../../../ads/native_ad_widget.dart';
import '../../../../../theme.dart';
import '../../../search/presentation/screens/search_screen.dart' show searchSuggestionsProvider;

class BuyerHomeScreen extends ConsumerStatefulWidget {
  const BuyerHomeScreen({super.key});
  @override ConsumerState<BuyerHomeScreen> createState() => _BuyerHomeScreenState();
}

class _BuyerHomeScreenState extends ConsumerState<BuyerHomeScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final LayerLink _searchLayerLink = LayerLink();
  OverlayEntry? _suggestionsOverlay;
  Timer? _searchDebounce;
  final ScrollController _categoryCtrl = ScrollController();
  final ScrollController _featuredCtrl = ScrollController();
  Timer? _categoryTimer;
  Timer? _featuredTimer;
  static const Color brandAccent = WeAfricaTheme.accent;
  static const Color surfaceWarm = Color(0xFFF9F9F5);

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(nearbyFeedNotifierProvider.notifier).loadRealData(ref, 'MW');
      ref.read(recommendationProvider.notifier).loadTrending();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        ref.read(recommendationProvider.notifier).loadForYou(uid);
      }
    });
    _categoryTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_categoryCtrl.hasClients || !_categoryCtrl.position.hasContentDimensions) return;
      final max = _categoryCtrl.position.maxScrollExtent;
      final next = _categoryCtrl.offset + 160;
      _categoryCtrl.animateTo(next >= max ? 0 : next, duration: const Duration(milliseconds: 650), curve: Curves.easeInOut);
    });
    _featuredTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!_featuredCtrl.hasClients || !_featuredCtrl.position.hasContentDimensions) return;
      final max = _featuredCtrl.position.maxScrollExtent;
      final next = _featuredCtrl.offset + 200;
      _featuredCtrl.animateTo(next >= max ? 0 : next, duration: const Duration(milliseconds: 700), curve: Curves.easeInOut);
    });
    _searchFocusNode.addListener(() {
      if (!_searchFocusNode.hasFocus) {
        // Small delay so a tap on a suggestion registers before we tear the overlay down.
        Future.delayed(const Duration(milliseconds: 150), _removeSuggestionsOverlay);
      }
    });
  }

  void _onSearchChanged(String value) {
    setState(() {}); // keeps the existing local "nearby" carousel filter behavior
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      _updateSuggestionsOverlay(value.trim());
    });
  }

  void _updateSuggestionsOverlay(String query) {
    _removeSuggestionsOverlay();
    if (query.length < 2 || !_searchFocusNode.hasFocus) return;
    _suggestionsOverlay = _buildSuggestionsOverlayEntry(query);
    Overlay.of(context).insert(_suggestionsOverlay!);
  }

  void _removeSuggestionsOverlay() {
    _suggestionsOverlay?.remove();
    _suggestionsOverlay = null;
  }

  OverlayEntry _buildSuggestionsOverlayEntry(String query) {
    return OverlayEntry(
      builder: (overlayContext) => Positioned(
        width: MediaQuery.of(context).size.width - 32,
        child: CompositedTransformFollower(
          link: _searchLayerLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 58),
          child: Material(
            elevation: 8,
            borderRadius: BorderRadius.circular(16),
            child: Consumer(
              builder: (context, ref, _) {
                final suggestionsAsync = ref.watch(searchSuggestionsProvider(query));
                return suggestionsAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (products) {
                    if (products.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text('No results for "$query"', style: TextStyle(color: Colors.grey.shade600)),
                      );
                    }
                    return ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 320),
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shrinkWrap: true,
                        itemCount: products.length,
                        separatorBuilder: (_, __) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final p = products[i];
                          return ListTile(
                            dense: true,
                            leading: const Icon(Icons.search, size: 18, color: Color(0xFF6B7280)),
                            title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                            subtitle: Text('${p.categoryName} · ${p.currency} ${p.price.toStringAsFixed(0)}', style: const TextStyle(fontSize: 12)),
                            onTap: () {
                              _removeSuggestionsOverlay();
                              _searchFocusNode.unfocus();
                              context.push('/product/${p.id}');
                            },
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _categoryTimer?.cancel();
    _featuredTimer?.cancel();
    _searchDebounce?.cancel();
    _removeSuggestionsOverlay();
    _searchCtrl.dispose();
    _searchFocusNode.dispose();
    _categoryCtrl.dispose();
    _featuredCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(nearbyFeedNotifierProvider);
    final recState = ref.watch(recommendationProvider);
    final query = _searchCtrl.text.trim().toLowerCase();
    final searchedProducts = query.isEmpty ? feedState.filteredNearby : feedState.filteredNearby.where((p) => p.name.toLowerCase().contains(query) || p.categoryName.toLowerCase().contains(query) || (p.location ?? '').toLowerCase().contains(query)).toList();

    final justArrived = List<Product>.from(feedState.nearbyProducts)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final forYou = recState.recommendedForYou.isNotEmpty ? recState.recommendedForYou : recState.trendingProducts;
    final popularThisWeek = List<Product>.from(feedState.nearbyProducts)
      ..sort((a, b) => (b.viewCount + b.shareCount).compareTo(a.viewCount + a.shareCount));

    return Scaffold(
      backgroundColor: surfaceWarm,
      body: SafeArea(child: CustomScrollView(physics: const BouncingScrollPhysics(), slivers: [
        SliverToBoxAdapter(child: _topBar(context)),
        SliverToBoxAdapter(child: _locationPill(ref)),
        SliverToBoxAdapter(child: _searchSection(context)),
        SliverToBoxAdapter(child: _heroSection()),
        SliverToBoxAdapter(child: const SizedBox(height: 8)),
        SliverToBoxAdapter(child: _sectionLabel(context, 'Categories', action: 'Browse all →', route: '/categories')),
        SliverToBoxAdapter(child: _categoryRow(context)),
        SliverToBoxAdapter(child: const SizedBox(height: 20)),
        SliverToBoxAdapter(child: _sectionLabel(context, '⚡ Flash Deals', action: 'View all →', route: '/categories')),
        SliverToBoxAdapter(child: _flashDealsSection()),
        SliverToBoxAdapter(child: const SizedBox(height: 20)),
        SliverToBoxAdapter(child: _sectionLabel(context, '📍 Near You', action: 'View all →', route: '/categories')),
        SliverToBoxAdapter(child: _horizontalProductSection(searchedProducts, 160, 190)),
        SliverToBoxAdapter(child: const SizedBox(height: 16)),
        SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Center(child: MarketplaceBannerAd()))),
        SliverToBoxAdapter(child: const SizedBox(height: 20)),
        SliverToBoxAdapter(child: _sectionLabel(context, '🔥 Trending Now', action: 'See all →', route: '/categories')),
        SliverToBoxAdapter(child: _trendingCarousel()),
        SliverToBoxAdapter(child: const SizedBox(height: 12)),
        const SliverToBoxAdapter(child: MarketplaceNativeAd()),
        SliverToBoxAdapter(child: const SizedBox(height: 20)),
        SliverToBoxAdapter(child: _sectionLabel(context, '🆕 Just Arrived', action: 'View all →', route: '/categories')),
        SliverToBoxAdapter(child: _horizontalProductSection(justArrived, 160, 190)),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _recommendationSection()),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _sectionLabel(context, 'For You', action: 'See all →', route: '/categories')),
        SliverToBoxAdapter(child: _horizontalProductSection(forYou, 160, 190)),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _sectionLabel(context, '🚗 Vehicles', action: 'View all →', route: '/vehicles')),
        SliverToBoxAdapter(child: _categoryProductSection('vehicle', 6, 170, 190)),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _sectionLabel(context, '🏠 Property', action: 'View all →', route: '/property')),
        SliverToBoxAdapter(child: _categoryProductSection('property', 6, 170, 190)),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _sectionLabel(context, '🛒 Secondhand Market', action: 'Shop all', route: '/secondhand')),
        SliverToBoxAdapter(child: _secondhandSection()),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _sectionLabel(context, '🏪 Local Businesses', action: 'Browse', route: '/local-businesses')),
        SliverToBoxAdapter(child: _localBusinessesSection()),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _sectionLabel(context, '💎 Sponsored Products', action: '', route: '')),
        SliverToBoxAdapter(child: _sponsoredSection()),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _sectionLabel(context, '💼 Jobs Near You', action: 'Browse all →', route: '/jobs')),
        SliverToBoxAdapter(child: _jobsSection()),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _sectionLabel(context, '🔥 Popular This Week', action: 'See all →', route: '/categories')),
        SliverToBoxAdapter(child: _horizontalProductSection(popularThisWeek, 160, 190, limit: 6)),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _sectionLabel(context, '👁 Recently Viewed', action: 'Continue', route: '/categories')),
        SliverToBoxAdapter(child: _recentlyViewedSection()),
        SliverToBoxAdapter(child: const SizedBox(height: 24)),
        SliverToBoxAdapter(child: _verificationBanner()),
        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ])),
      floatingActionButton: Container(width: 60, height: 60, decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), gradient: WeAfricaTheme.goldGradient, boxShadow: [BoxShadow(color: brandAccent.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6))]), child: FloatingActionButton(backgroundColor: Colors.transparent, elevation: 0, onPressed: () => _showPostOptions(context), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)), child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt_rounded, color: Colors.white, size: 24), SizedBox(height: 2), Text('Sell', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800))]))),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _bottomNav(),
    );
  }

  // ═══════════════════════════════════ SECTIONS ═══════════════════════════════════

  Widget _notificationBell() {
    final userId = ref.watch(currentUserProvider)?.uid;
    final unreadCount = userId != null ? ref.watch(unreadCountProvider(userId)).valueOrNull ?? 0 : 0;
    return Stack(children: [
      IconButton(icon: const Icon(Icons.notifications_outlined, size: 24), onPressed: () => context.push('/notifications')),
      if (unreadCount > 0)
        Positioned(
          right: 6,
          top: 6,
          child: Container(
            width: 16,
            height: 16,
            decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
            child: Center(child: Text(unreadCount > 9 ? '9+' : '$unreadCount', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold))),
          ),
        ),
    ]);
  }

  Widget _topBar(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: Row(children: [
    Flexible(child: GestureDetector(
onTap:()=>context.push('/'),
child:const Column(
crossAxisAlignment:CrossAxisAlignment.start,
mainAxisSize: MainAxisSize.min,
children:[
Text.rich(
TextSpan(
children:[
TextSpan(text:'We',style:TextStyle(color:Color(0xFF0B5D3B))),
TextSpan(text:'Africa',style:TextStyle(color:Color(0xFF111111))),
],
),
maxLines: 1,
overflow: TextOverflow.ellipsis,
style:TextStyle(fontSize:34,fontWeight:FontWeight.w900,letterSpacing:-1.2),
),
Text('— MARKETPLACE —',maxLines: 1,overflow: TextOverflow.ellipsis,style:TextStyle(color:Color(0xFFE86A12),fontSize:12,fontWeight:FontWeight.w900,letterSpacing:2.4)),
],
),
)),
const SizedBox(width: 12),
    const Spacer(),
    _notificationBell(),
    IconButton(icon: const Icon(Icons.chat_bubble_outline, size: 24), onPressed: () => context.push('/chats')),
  ]));

  Widget _locationPill(WidgetRef ref) => Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 4), child: InkWell(onTap: () => context.push('/location-settings'), borderRadius: BorderRadius.circular(WeAfricaTheme.rFull), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFE8F0E4), borderRadius: BorderRadius.circular(WeAfricaTheme.rFull)), child: Row(mainAxisSize: MainAxisSize.min, children: [Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF22C55E), shape: BoxShape.circle)), const SizedBox(width: 6), Flexible(child: Text('📍 ${ref.watch(marketplaceLocationProvider)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500))), const SizedBox(width: 4), const Text('Change', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: brandAccent))]))));

  Widget _searchSection(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Row(children: [
    Expanded(child: CompositedTransformTarget(link: _searchLayerLink, child: Container(height: 52, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(WeAfricaTheme.rXl), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 3))]), child: TextField(controller: _searchCtrl, focusNode: _searchFocusNode, onChanged: _onSearchChanged, onTap: () { if (_searchCtrl.text.trim().length >= 2) _updateSuggestionsOverlay(_searchCtrl.text.trim()); }, decoration: InputDecoration(hintText: 'Search products, jobs, services...', hintStyle: TextStyle(fontSize: 14, color: Colors.grey.shade400), prefixIcon: Container(margin: const EdgeInsets.all(8), decoration: BoxDecoration(gradient: WeAfricaTheme.goldGradient, borderRadius: BorderRadius.circular(12)), child: const Icon(Icons.search_rounded, color: Colors.white, size: 22)), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 14)))))),
    const SizedBox(width: 10),
    InkWell(onTap: () => _showAllCategories(context), borderRadius: BorderRadius.circular(WeAfricaTheme.rMd), child: Container(width: 52, height: 52, decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(WeAfricaTheme.rMd), boxShadow: [BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.2), blurRadius: 10, offset: const Offset(0, 4))]), child: const Icon(Icons.apps_rounded, color: Colors.white, size: 26))),
  ]));

  Widget _heroSection() => Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), child: Container(padding: const EdgeInsets.all(30), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF0B5D3B), Color(0xFF0F7A4B)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(WeAfricaTheme.r2xl), boxShadow: [BoxShadow(color: const Color(0xFF0F172A).withValues(alpha: 0.25), blurRadius: 20, offset: const Offset(0, 8))]), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    AnimatedSwitcher(
duration: const Duration(milliseconds: 600),
child: Text(
[
"Malawi's all-in-one\ndigital marketplace",
"Support African.\nShop African.\nGrow Africa.",
"ONE AFRICA.\nENDLESS\nOPPORTUNITIES.",
][DateTime.now().second ~/ 4 % 3],
key: ValueKey(DateTime.now().second ~/ 4 % 3),
style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, height: 1.2, letterSpacing: -0.5),
),
),
    const SizedBox(height: 8),
    RichText(text: TextSpan(children: [_heroTagSpan('Buy'), const TextSpan(text: ' • ', style: TextStyle(color: Colors.white70)), _heroTagSpan('Sell'), const TextSpan(text: ' • ', style: TextStyle(color: Colors.white70)), _heroTagSpan('Jobs'), const TextSpan(text: ' • ', style: TextStyle(color: Colors.white70)), _heroTagSpan('Services')])),
    const SizedBox(height: 16),
    Wrap(spacing: 10, runSpacing: 8, children: [_heroStat('500+', 'Sellers'), _heroStat('10k+', 'Products'), _heroStat('🇲🇼', 'Made For Malawi')]),
  ])));

  TextSpan _heroTagSpan(String text) => TextSpan(text: text, style: TextStyle(color: const Color(0xFFF5A623).withValues(alpha: 0.9), fontWeight: FontWeight.w700, fontSize: 14));
  Widget _heroStat(String value, String label) => Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(WeAfricaTheme.rSm), border: Border.all(color: Colors.white.withValues(alpha: 0.15))), child: Row(mainAxisSize: MainAxisSize.min, children: [Text(value, style: const TextStyle(color: Color(0xFFF5A623), fontSize: 15, fontWeight: FontWeight.w800)), const SizedBox(width: 4), Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11, fontWeight: FontWeight.w500))]));

  // Blueprint v1 home: exactly the 8 launch categories, plus a "More" tile
  // for everything else (Agriculture, Secondhand, B2B, ...).
  Widget _categoryRow(BuildContext context) {
    final items = [_Qa('Vehicles', Icons.directions_car_rounded, const Color(0xFFFFF0D0), const Color(0xFFB45309), '/vehicles'), _Qa('Phones', Icons.phone_iphone_rounded, const Color(0xFFDBEAFE), const Color(0xFF1E40AF), '/phones-tablets'), _Qa('Electronics', Icons.devices_rounded, const Color(0xFFD1FAE5), const Color(0xFF065F46), '/electronics'), _Qa('Property', Icons.home_work_rounded, const Color(0xFFFCE7F3), const Color(0xFF9D174D), '/property'), _Qa('Fashion', Icons.checkroom_rounded, const Color(0xFFF3E8FF), const Color(0xFF6B21A8), '/fashion'), _Qa('Jobs', Icons.work_outline_rounded, const Color(0xFFE0E7FF), const Color(0xFF3730A3), '/jobs'), _Qa('Services', Icons.handyman_rounded, const Color(0xFFFED7AA), const Color(0xFF9A3412), '/services'), _Qa('Home & Furniture', Icons.chair_rounded, const Color(0xFFFEE2E2), const Color(0xFF991B1B), '/home-garden')];
    return SizedBox(height: 100, child: ListView.separated(controller: _categoryCtrl, scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: items.length + 1, separatorBuilder: (_, __) => const SizedBox(width: 10), itemBuilder: (_, i) {
      if (i == items.length) {
        return SizedBox(width: 76, child: InkWell(onTap: () => _showAllCategories(context), borderRadius: BorderRadius.circular(WeAfricaTheme.rXl), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(width: 52, height: 52, decoration: BoxDecoration(color: const Color(0xFFF0F0EB), borderRadius: BorderRadius.circular(WeAfricaTheme.rLg)), child: const Icon(Icons.more_horiz_rounded, color: Color(0xFF444444), size: 26)), const SizedBox(height: 6), const Text('More', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF444444)), textAlign: TextAlign.center)])));
      }
      final item = items[i]; return SizedBox(width: 76, child: InkWell(onTap: () => context.push(item.route), borderRadius: BorderRadius.circular(WeAfricaTheme.rXl), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(width: 52, height: 52, decoration: BoxDecoration(color: item.bg, borderRadius: BorderRadius.circular(WeAfricaTheme.rLg), boxShadow: [BoxShadow(color: item.color.withValues(alpha: 0.12), blurRadius: 8, offset: const Offset(0, 3))]), child: Icon(item.icon, color: item.color, size: 26)), const SizedBox(height: 6), Text(item.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF444444)), textAlign: TextAlign.center)])));}));
  }

  Widget _flashDealsSection() {
    final state = ref.watch(nearbyFeedNotifierProvider);
    final deals = state.availableNowProducts.isNotEmpty ? state.availableNowProducts.take(6).toList() : state.nearbyProducts.take(6).toList();
    if (deals.isEmpty) return const SizedBox.shrink();
    return SizedBox(height: 200, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: deals.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: 160, child: _flashDealCard(deals[i]))));
  }

  Widget _flashDealCard(Product product) {
    final imageUrl = product.imageUrls.isNotEmpty ? product.imageUrls.first : null;
    return InkWell(onTap: () => context.push('/product/${product.id}'), borderRadius: BorderRadius.circular(WeAfricaTheme.rLg), child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(WeAfricaTheme.rLg), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 10, offset: const Offset(0, 3))]), clipBehavior: Clip.antiAlias, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Stack(children: [SizedBox(height: 110, width: double.infinity, child: imageUrl != null ? CachedNetworkImage(imageUrl: imageUrl, fit: BoxFit.cover, placeholder: (_, __) => Container(color: Colors.grey.shade100), errorWidget: (_, __, ___) => Container(color: const Color(0xFFE8F0E4), child: const Icon(Icons.image, color: Color(0xFFA0B89A)))) : Container(color: const Color(0xFFE8F0E4), child: const Icon(Icons.image, color: Color(0xFFA0B89A)))), Positioned(left: 8, top: 8, child: Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFEF4444), Color(0xFFDC2626)]), borderRadius: BorderRadius.circular(6)), child: const Text('HOT DEAL', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800))))]),
      Padding(padding: const EdgeInsets.all(8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(CurrencyFormatter.format(product.price, product.currency), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Color(0xFFEF4444))), const SizedBox(height: 2), Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)), const SizedBox(height: 2), Text(product.location ?? 'Malawi', style: TextStyle(fontSize: 10, color: Colors.grey.shade500))])),
    ])));
  }

  Widget _horizontalProductSection(List<Product> products, double cardWidth, double height, {int limit = 8}) {
    final display = products.take(limit).toList();
    if (display.isEmpty) return const SizedBox.shrink();
    return SizedBox(height: height, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: display.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: cardWidth, child: ProductCard(product: display[i], onTap: () => context.push('/product/${display[i].id}')))));
  }

  Widget _categoryProductSection(String categoryKeyword, int limit, double cardWidth, double height) {
    final state = ref.watch(nearbyFeedNotifierProvider);
    final filtered = state.nearbyProducts.where((p) => p.categoryName.toLowerCase().contains(categoryKeyword)).take(limit).toList();
    if (filtered.isEmpty) return const SizedBox.shrink();
    return SizedBox(height: height, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: filtered.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: cardWidth, child: ProductCard(product: filtered[i], onTap: () => context.push('/product/${filtered[i].id}')))));
  }

  Widget _trendingCarousel() {
    final state = ref.watch(nearbyFeedNotifierProvider);
    final recState = ref.watch(recommendationProvider);
    final products = recState.trendingProducts.isNotEmpty ? recState.trendingProducts : state.nearbyProducts.take(8).toList();
    if (products.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      SizedBox(height: 260, child: ListView.separated(controller: _featuredCtrl, scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: products.length.clamp(0, 10), separatorBuilder: (_, __) => const SizedBox(width: 14), itemBuilder: (_, i) => SizedBox(width: 190, child: ProductCard(product: products[i], onTap: () => context.push('/product/${products[i].id}'))))),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: List.generate(products.length.clamp(0, 10), (i) => AnimatedContainer(duration: const Duration(milliseconds: 300), width: i == 0 ? 20 : 6, height: 6, margin: const EdgeInsets.symmetric(horizontal: 3), decoration: BoxDecoration(borderRadius: BorderRadius.circular(3), color: i == 0 ? brandAccent : const Color(0xFFD1D5DB))))),
    ]);
  }

  Widget _recommendationSection() {
    final recState = ref.watch(recommendationProvider);
    if (recState.isLoading) return const Padding(padding: EdgeInsets.all(30), child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
    final products = recState.recommendedForYou.isNotEmpty ? recState.recommendedForYou : recState.trendingProducts;
    if (products.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 14), child: Row(children: [Container(width: 34, height: 34, decoration: BoxDecoration(gradient: WeAfricaTheme.purpleGradient, borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18)), const SizedBox(width: 10), Expanded(child: const Text('⭐ Recommended For You', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A)))), InkWell(onTap: () => context.push('/search'), borderRadius: BorderRadius.circular(WeAfricaTheme.rFull), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFF0F0EB), borderRadius: BorderRadius.circular(WeAfricaTheme.rFull)), child: const Row(mainAxisSize: MainAxisSize.min, children: [Text('See all', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: WeAfricaTheme.accentDark)), SizedBox(width: 4), Icon(Icons.arrow_forward_rounded, size: 14, color: WeAfricaTheme.accentDark)])))])),
      SizedBox(height: 250, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: products.length.clamp(0, 10), separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: 220, child: ProductCard(product: products[i], onTap: () => context.push('/product/${products[i].id}'))))),
    ]);
  }

  Widget _secondhandSection() {
    final state = ref.watch(nearbyFeedNotifierProvider);
    final items = state.nearbyProducts.where((p) => p.condition != 'New').take(6).toList();
    if (items.isEmpty) return const SizedBox(height: 60, child: Center(child: Text('No secondhand items available', style: TextStyle(color: Colors.grey))));
    return SizedBox(height: 190, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: items.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: 160, child: ProductCard(product: items[i], onTap: () => context.push('/product/${items[i].id}')))));
  }

  Widget _localBusinessesSection() {
    final businessesAsync = ref.watch(businessDirectoryProvider(const BusinessSearchParams()));
    return businessesAsync.when(
      loading: () => const SizedBox(height: 130, child: Center(child: CircularProgressIndicator(strokeWidth: 2))),
      error: (_, __) => const SizedBox.shrink(),
      data: (businesses) {
        if (businesses.isEmpty) return const SizedBox.shrink();
        final display = businesses.take(6).toList();
        return SizedBox(height: 130, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: display.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: 140, child: _BusinessCard(business: display[i]))));
      },
    );
  }

  Widget _sponsoredSection() {
    final state = ref.watch(nearbyFeedNotifierProvider);
    final sponsored = state.nearbyProducts.where((p) => p.isSponsored).take(4).toList();
    if (sponsored.isEmpty) return const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text('Boost your listing to appear here ✨', style: TextStyle(color: Colors.grey, fontSize: 13)));
    return SizedBox(height: 190, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: sponsored.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) => SizedBox(width: 220, child: ProductCard(product: sponsored[i], onTap: () => context.push('/product/${sponsored[i].id}')))));
  }

  Widget _jobsSection() {
    final jobsAsync = ref.watch(jobsProvider);
    return jobsAsync.when(loading: () => const SizedBox(height: 100, child: Center(child: CircularProgressIndicator(strokeWidth: 2))), error: (_, __) => const SizedBox.shrink(), data: (jobs) {
      if (jobs.isEmpty) return const SizedBox.shrink();
      return SizedBox(height: 130, child: ListView.separated(scrollDirection: Axis.horizontal, physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(horizontal: 16), itemCount: jobs.length.clamp(0, 6), separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) { final job = jobs[i]; final jc = _jobColor(job.title); return SizedBox(width: 150, child: InkWell(onTap: () => context.push('/jobs'), borderRadius: BorderRadius.circular(WeAfricaTheme.rMd), child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(WeAfricaTheme.rMd), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3))]), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(width: 44, height: 44, decoration: BoxDecoration(color: jc.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)), child: Icon(_jobIcon(job.title), color: jc, size: 22)), const SizedBox(height: 10), Padding(padding: const EdgeInsets.symmetric(horizontal: 12), child: Text(job.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF333333)), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center))]))));}));
    });
  }

  // ─── RECENTLY VIEWED (providers match real product IDs) ───
  Widget _recentlyViewedSection() {
    final recentIds = ref.watch(recentlyViewedProvider);
    if (recentIds.isEmpty) return const SizedBox.shrink();
    final allProducts = ref.watch(nearbyFeedNotifierProvider).nearbyProducts;
    final recent = <Product>[];
    for (final id in recentIds) {
      final match = allProducts.where((p) => p.id == id);
      if (match.isNotEmpty) recent.add(match.first);
      if (recent.length >= 6) break;
    }
    if (recent.isEmpty) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: recent.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 3.0, crossAxisSpacing: 12, mainAxisSpacing: 10), itemBuilder: (_, i) => InkWell(onTap: () => context.push('/product/${recent[i].id}'), borderRadius: BorderRadius.circular(WeAfricaTheme.rMd), child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(WeAfricaTheme.rMd)), padding: const EdgeInsets.symmetric(horizontal: 12), child: Row(children: [Icon(Icons.shopping_bag, size: 20, color: brandAccent), const SizedBox(width: 8), Expanded(child: Text(recent[i].name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)))])))));
  }

  Widget _verificationBanner() => Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12), decoration: BoxDecoration(color: const Color(0xFFF0F9E8), borderRadius: BorderRadius.circular(WeAfricaTheme.rMd), border: Border.all(color: const Color(0xFFB7E99E), width: 1)), child: Row(children: [Container(width: 38, height: 38, decoration: BoxDecoration(color: const Color(0xFFD1FAE5), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.verified_user_rounded, color: Color(0xFF166534), size: 20)), const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Build trust, sell faster', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)), Text('Verified sellers get 3x more orders', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Colors.grey.shade600))])), const SizedBox(width: 8), InkWell(onTap: () => context.push('/business-verification'), borderRadius: BorderRadius.circular(WeAfricaTheme.rFull), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF22C55E), Color(0xFF16A34A)]), borderRadius: BorderRadius.circular(WeAfricaTheme.rFull)), child: const Text('Verify', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700))))])));

  Widget _sectionLabel(BuildContext context, String title, {String? action, String? route}) => Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 12), child: Row(children: [Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: Color(0xFF1A1A1A), letterSpacing: -0.3))), if (action != null && action.isNotEmpty && route != null && route.isNotEmpty) InkWell(onTap: () => context.push(route), borderRadius: BorderRadius.circular(WeAfricaTheme.rFull), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFF0F0EB), borderRadius: BorderRadius.circular(WeAfricaTheme.rFull)), child: Row(mainAxisSize: MainAxisSize.min, children: [Text(action, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: WeAfricaTheme.accentDark)), if (action.endsWith('→') || action.endsWith('>')) ...[const SizedBox(width: 4), const Icon(Icons.arrow_forward_rounded, size: 14, color: WeAfricaTheme.accentDark)]])))]));

  IconData _jobIcon(String title) { final t = title.toLowerCase(); if (t.contains('driver')) return Icons.local_shipping; if (t.contains('security')) return Icons.security; if (t.contains('clean')) return Icons.cleaning_services; if (t.contains('cook')||t.contains('chef')) return Icons.restaurant; if (t.contains('sales')) return Icons.trending_up; if (t.contains('teach')) return Icons.school; if (t.contains('nurse')||t.contains('doctor')) return Icons.medical_services; if (t.contains('engineer')||t.contains('tech')) return Icons.engineering; return Icons.work; }
  Color _jobColor(String title) { final t = title.toLowerCase(); if (t.contains('driver')) return const Color(0xFF2563EB); if (t.contains('security')) return const Color(0xFF7C3AED); if (t.contains('clean')) return const Color(0xFF059669); if (t.contains('cook')||t.contains('chef')) return const Color(0xFFDC2626); if (t.contains('sales')) return const Color(0xFFEA580C); if (t.contains('teach')) return const Color(0xFF0891B2); if (t.contains('nurse')||t.contains('doctor')) return const Color(0xFFBE123C); if (t.contains('engineer')||t.contains('tech')) return const Color(0xFF4F46E5); return brandAccent; }

  Widget _bottomNav() => BottomAppBar(color: Colors.white, shape: const CircularNotchedRectangle(), notchMargin: 8, child: SizedBox(height: 68, child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [_NavItem(icon: Icons.home_rounded, label: 'Home', active: true, route: '/'), _NavItem(icon: Icons.grid_view_rounded, label: 'Categories', route: '/categories'), const SizedBox(width: 78), _NavItem(icon: Icons.chat_bubble_outline_rounded, label: 'Messages', route: '/chats'), _NavItem(icon: Icons.person_outline_rounded, label: 'Account', route: '/profile')])));

  // ─── CITY SELECTOR BOTTOM SHEET ───
  void _showCitySelector(BuildContext context) {
    final currentCity = ref.read(marketplaceLocationProvider);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('Select City', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            ),
            for (final city in supportedCities)
              ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: brandAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.location_city, color: WeAfricaTheme.accent),
                ),
                title: Text('$city, Malawi', style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: currentCity == city
                    ? const Icon(Icons.check_circle, color: WeAfricaTheme.accent)
                    : null,
                onTap: () async {
                  await ref.read(marketplaceLocationProvider.notifier).setCity(city);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _showAllCategories(BuildContext context) { final cats = [('Vehicles', Icons.directions_car_rounded, '/vehicles'), ('Phones & Tablets', Icons.phone_iphone_rounded, '/phones-tablets'), ('Electronics', Icons.devices_rounded, '/electronics'), ('Property', Icons.home_work_rounded, '/property'), ('Jobs', Icons.work_outline_rounded, '/jobs'), ('Services', Icons.handyman_rounded, '/services'), ('Fashion', Icons.checkroom_rounded, '/fashion'), ('Home & Garden', Icons.chair_rounded, '/home-garden'), ('Agriculture', Icons.agriculture_rounded, '/agriculture'), ('B2B', Icons.business_center_rounded, '/wholesale-marketplace'), ('View All Categories', Icons.apps_rounded, '/search')]; showModalBottomSheet(context: context, showDragHandle: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))), builder: (_) => SafeArea(child: ListView.separated(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), itemCount: cats.length + 1, separatorBuilder: (_, __) => const Divider(height: 1), itemBuilder: (ctx, i) { if (i == 0) return const Padding(padding: EdgeInsets.only(bottom: 12), child: Text('Browse all', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800))); final c = cats[i-1]; return ListTile(leading: Container(width: 40, height: 40, decoration: BoxDecoration(color: brandAccent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)), child: Icon(c.$2, color: brandAccent)), title: Text(c.$1, style: const TextStyle(fontWeight: FontWeight.w600)), trailing: const Icon(Icons.chevron_right_rounded), onTap: () { Navigator.pop(ctx); context.push(c.$3); }); }))); }
  void _showPostOptions(BuildContext context) => showModalBottomSheet(context: context, showDragHandle: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))), builder: (_) => SafeArea(child: ListView(shrinkWrap: true, padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [const Text('Post on WeAfrica', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)), const SizedBox(height: 8), _postOption(Icons.shopping_bag_rounded, 'Sell a Product', () => context.push('/seller/add-product')), _postOption(Icons.bolt_rounded, 'Quick Sell', () => context.push('/seller/quick-sell')), _postOption(Icons.work_outline_rounded, 'Post a Job', () => context.push('/employer/post-job')), _postOption(Icons.badge_rounded, 'Create Job Seeker Profile', () => context.push('/onboarding/job-seeker'))])));
  Widget _postOption(IconData icon, String title, VoidCallback onTap) => ListTile(leading: Container(width: 42, height: 58, decoration: BoxDecoration(color: brandAccent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: brandAccent)), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)), trailing: const Icon(Icons.chevron_right_rounded, size: 20), onTap: () { Navigator.pop(context); onTap(); });
}

class _NavItem extends StatelessWidget { final IconData icon; final String label; final bool active; final String route; const _NavItem({required this.icon, required this.label, required this.route, this.active = false}); @override Widget build(BuildContext context) => InkWell(onTap: () => context.go(route), borderRadius: BorderRadius.circular(12), child: Column(mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min, children: [Icon(icon, color: active ? WeAfricaTheme.accent : Colors.grey.shade400, size: 26), const SizedBox(height: 3), Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: active ? const Color(0xFF333333) : Colors.grey.shade400, fontWeight: active ? FontWeight.w700 : FontWeight.w500, fontSize: 11))])); }
class _Qa { final String label; final IconData icon; final Color bg, color; final String route; const _Qa(this.label, this.icon, this.bg, this.color, this.route); }

class _BusinessCard extends StatelessWidget {
  final BusinessProfile business;
  const _BusinessCard({required this.business});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/business/${business.userId}'),
      borderRadius: BorderRadius.circular(WeAfricaTheme.rMd),
      child: Container(
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(WeAfricaTheme.rMd), boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 10, offset: const Offset(0, 3))]),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: WeAfricaTheme.accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
              child: business.bannerUrl != null && business.bannerUrl!.isNotEmpty
                  ? ClipRRect(borderRadius: BorderRadius.circular(12), child: CachedNetworkImage(imageUrl: business.bannerUrl!, fit: BoxFit.cover, errorWidget: (_, __, ___) => const Icon(Icons.store_rounded, color: WeAfricaTheme.accent, size: 22)))
                  : const Icon(Icons.store_rounded, color: WeAfricaTheme.accent, size: 22),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(business.businessName.isNotEmpty ? business.businessName : 'WeAfrica Business', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF333333)), maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 4),
            Text(business.category ?? 'Business', style: TextStyle(fontSize: 11, color: Colors.grey.shade500), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
