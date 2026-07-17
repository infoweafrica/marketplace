import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/repositories/admin_repository.dart';
import '../providers/admin_provider.dart';
import '../widgets/admin_detail_card.dart';

/// Social Commerce admin: product videos, live sessions, creator storefronts
class AdminSocialCommerceScreen extends ConsumerStatefulWidget {
  const AdminSocialCommerceScreen({super.key});
  @override
  ConsumerState<AdminSocialCommerceScreen> createState() =>
      _AdminSocialCommerceScreenState();
}

class _AdminSocialCommerceScreenState
    extends ConsumerState<AdminSocialCommerceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(
      () => setState(() => _tabIndex = _tabController.index),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('Social Commerce'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.videocam), text: 'Videos'),
            Tab(icon: Icon(Icons.live_tv), text: 'Live'),
            Tab(icon: Icon(Icons.storefront), text: 'Storefronts'),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildVideosTab(theme),
          _buildLiveTab(theme),
          _buildStorefrontsTab(theme),
        ],
      ),
    );
  }

  void _refresh() {
    // Refresh all related providers
    ref.invalidate(adminSocialVideosProvider);
    ref.invalidate(adminLiveSessionsProvider);
    ref.invalidate(adminCreatorStorefrontsProvider);
  }

  // ═══ Videos Tab ═══
  Widget _buildVideosTab(ThemeData theme) {
    final async = ref.watch(adminSocialVideosProvider);
    return async.when(
      data: (videos) => videos.isEmpty
          ? Center(
              child: Text(
                'No product videos yet',
                style: theme.textTheme.bodyLarge,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: videos.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final v = videos[i];
                final st = v['moderation_status'] as String? ?? 'pending';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _modColor(st).withValues(alpha: 0.15),
                    child: Icon(Icons.videocam, color: _modColor(st), size: 20),
                  ),
                  title: Text(
                    v['caption'] as String? ?? 'No caption',
                    maxLines: 2,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${v['seller_id'] ?? ''} · ${v['view_count'] ?? 0} views · ${v['like_count'] ?? 0} likes',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildModChip(st),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert, size: 18),
                        onSelected: (act) =>
                            _handleVideoAction(v['id'] as String? ?? '', act),
                        itemBuilder: (_) => [
                          if (st == 'pending')
                            const PopupMenuItem(
                              value: 'approve',
                              child: Text('Approve'),
                            ),
                          if (st == 'pending')
                            PopupMenuItem(
                              value: 'reject',
                              child: Text(
                                'Reject',
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          const PopupMenuItem(
                            value: 'feature',
                            child: Text('Feature'),
                          ),
                          const PopupMenuItem(
                            value: 'remove',
                            child: Text(
                              'Remove',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  onTap: () => _showVideoDetail(v),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _errorView(userFacingMessage(e)),
    );
  }

  void _handleVideoAction(String id, String action) async {
    final repo = ref.read(adminRepositoryProvider);
    switch (action) {
      case 'approve':
        await _audit(repo, 'approve_video', id);
        break;
      case 'reject':
        await _audit(repo, 'reject_video', id);
        break;
      case 'feature':
        await _audit(repo, 'feature_video', id);
        break;
      case 'remove':
        await _audit(repo, 'remove_video', id);
        break;
    }
    ref.invalidate(adminSocialVideosProvider);
  }

  void _showVideoDetail(Map<String, dynamic> v) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Video Detail'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (v['thumbnail_url'] != null)
                Image.network(
                  v['thumbnail_url'] as String,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              const SizedBox(height: 12),
              AdminDetailCard(
                title: 'Video Info',
                items: [
                  AdminDetailItem(
                    label: 'Video ID',
                    value: v['id']?.toString() ?? '',
                  ),
                  AdminDetailItem(
                    label: 'Product ID',
                    value: v['product_id']?.toString() ?? '',
                  ),
                  AdminDetailItem(
                    label: 'Seller',
                    value: v['seller_id']?.toString() ?? '',
                  ),
                  AdminDetailItem(
                    label: 'Type',
                    value: v['video_type']?.toString() ?? '',
                  ),
                  AdminDetailItem(
                    label: 'Duration',
                    value: '${v['duration_seconds'] ?? 0}s',
                  ),
                  AdminDetailItem(
                    label: 'Views',
                    value: '${v['view_count'] ?? 0}',
                  ),
                  AdminDetailItem(
                    label: 'Likes',
                    value: '${v['like_count'] ?? 0}',
                  ),
                  AdminDetailItem(
                    label: 'Shares',
                    value: '${v['share_count'] ?? 0}',
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
            },
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  // ═══ Live Tab ═══
  Widget _buildLiveTab(ThemeData theme) {
    final async = ref.watch(adminLiveSessionsProvider);
    return async.when(
      data: (sessions) => sessions.isEmpty
          ? Center(
              child: Text('No live sessions', style: theme.textTheme.bodyLarge),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: sessions.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final s = sessions[i];
                final status = s['status'] as String? ?? 'scheduled';
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: _liveColor(status).withValues(alpha: 0.15),
                    child: Icon(
                      Icons.live_tv,
                      color: _liveColor(status),
                      size: 20,
                    ),
                  ),
                  title: Text(
                    s['title'] as String? ?? 'Live Session',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s['seller_id'] ?? ''} · ${s['peak_viewers'] ?? 0} peak · ${s['total_sales'] ?? 0} sales',
                      ),
                      Text(
                        'Status: ${status.replaceAll('_', ' ').toUpperCase()}',
                        style: TextStyle(
                          fontSize: 11,
                          color: _liveColor(status),
                        ),
                      ),
                    ],
                  ),
                  trailing: PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 18),
                    onSelected: (act) {
                      if (act == 'feature') {
                        _audit(
                          ref.read(adminRepositoryProvider),
                          'feature_live',
                          s['id'] as String? ?? '',
                        );
                      }
                      ref.invalidate(adminLiveSessionsProvider);
                    },
                    itemBuilder: (_) => [
                      if (status == 'live')
                        const PopupMenuItem(
                          value: 'end',
                          child: Text('End Session'),
                        ),
                      if (status == 'scheduled')
                        const PopupMenuItem(
                          value: 'cancel',
                          child: Text(
                            'Cancel',
                            style: TextStyle(color: Colors.red),
                          ),
                        ),
                      const PopupMenuItem(
                        value: 'feature',
                        child: Text('Promote'),
                      ),
                    ],
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _errorView(userFacingMessage(e)),
    );
  }

  // ═══ Storefronts Tab ═══
  Widget _buildStorefrontsTab(ThemeData theme) {
    final async = ref.watch(adminCreatorStorefrontsProvider);
    return async.when(
      data: (storefronts) => storefronts.isEmpty
          ? Center(
              child: Text(
                'No creator storefronts yet',
                style: theme.textTheme.bodyLarge,
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(12),
              itemCount: storefronts.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (ctx, i) {
                final sf = storefronts[i];
                final featured = sf['is_featured'] == true;
                final verified = sf['is_verified_creator'] == true;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.deepPurple.withValues(alpha: 0.15),
                    child: const Icon(
                      Icons.storefront,
                      color: Colors.deepPurple,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    sf['seller_id'] as String? ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${sf['category'] ?? 'general'} · ${sf['total_followers'] ?? 0} followers · ${sf['total_products'] ?? 0} products',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (verified) _buildChip('Verified', Colors.green),
                      const SizedBox(width: 4),
                      if (featured) _buildChip('Featured', Colors.amber),
                      const SizedBox(width: 4),
                      PopupMenuButton<String>(
                        icon: const Icon(Icons.more_vert, size: 18),
                        onSelected: (act) {
                          final repo = ref.read(adminRepositoryProvider);
                          switch (act) {
                            case 'feature':
                              _audit(
                                repo,
                                'feature_storefront',
                                sf['id'] as String? ?? '',
                              );
                            case 'verify':
                              _audit(
                                repo,
                                'verify_creator',
                                sf['id'] as String? ?? '',
                              );
                            case 'highlight':
                              _audit(
                                repo,
                                'highlight_storefront',
                                sf['id'] as String? ?? '',
                              );
                          }
                          ref.invalidate(adminCreatorStorefrontsProvider);
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'feature',
                            child: Text('Feature on Home'),
                          ),
                          if (!verified)
                            const PopupMenuItem(
                              value: 'verify',
                              child: Text('Verify Creator'),
                            ),
                          const PopupMenuItem(
                            value: 'highlight',
                            child: Text('Highlight Today'),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => _errorView(userFacingMessage(e)),
    );
  }

  // ─── Helpers ───
  Future<void> _audit(AdminRepository r, String a, String id) async {
    try {
      await r.sendAdminNotification(
        userId: null,
        title: 'AUDIT: $a',
        body: 'Entity: $id',
        type: 'audit',
        category: 'social',
      );
    } catch (_) {}
  }

  Color _modColor(String s) => switch (s) {
    'approved' => Colors.green,
    'rejected' => Colors.red,
    _ => Colors.orange,
  };
  Color _liveColor(String s) => switch (s) {
    'live' => Colors.red,
    'ended' => Colors.grey,
    'scheduled' => Colors.blue,
    _ => Colors.orange,
  };
  Widget _buildModChip(String s) {
    final (l, c) = switch (s) {
      'approved' => ('Approved', Colors.green),
      'rejected' => ('Rejected', Colors.red),
      _ => ('Pending', Colors.orange),
    };
    return _buildChip(l, c);
  }

  Widget _buildChip(String l, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: c.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Text(
      l,
      style: TextStyle(color: c, fontSize: 10, fontWeight: FontWeight.w600),
    ),
  );
  Widget _errorView(String e) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.error_outline, size: 48),
        Text('Error: $e'),
        ElevatedButton(onPressed: _refresh, child: const Text('Retry')),
      ],
    ),
  );
}
