import 'package:flutter/material.dart';
import 'package:weafrica_marketplace/src/core/providers/theme_mode_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../../domain/entities/user.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_completion_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/orders/presentation/providers/orders_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/product/presentation/providers/product_provider.dart';
import 'package:weafrica_marketplace/src/features/marketplace/reviews/presentation/providers/reviews_provider.dart';

/// User Profile & Settings screen
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final authState = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Account'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: authState.when(
        data: (user) => user == null
            ? const Center(child: Text('Not logged in'))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Profile Header
                    Center(
                      child: Stack(
                        children: [
                          Column(
                            children: [
                              CircleAvatar(
                                radius: 40,
                                backgroundColor:
                                    theme.colorScheme.primaryContainer,
                                backgroundImage:
                                    user.photoUrl != null &&
                                        user.photoUrl!.isNotEmpty
                                    ? NetworkImage(user.photoUrl!)
                                    : null,
                                child: user.photoUrl == null ||
                                        user.photoUrl!.isEmpty
                                    ? Text(
                                        (user.displayName ?? '?')[0]
                                            .toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 32,
                                          color: theme.colorScheme.primary,
                                        ),
                                      )
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    user.displayName ?? 'User',
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.edit, size: 18),
                                    tooltip: 'Edit Profile',
                                    onPressed: () => context.push('/edit-profile'),
                                  ),
                                ],
                              ),
                              if (user.email != null)
                                Text(
                                  user.email!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.grey,
                                  ),
                                ),
                              const SizedBox(height: 4),
                              _buildVerificationBadge(theme),
                            ],
                          ),
                          Positioned(
                            bottom: 50,
                            right: 0,
                            child: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.green,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.camera_alt,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                onPressed: () => context.push('/profile-photo'),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    _buildCompleteProfileCard(theme),
                    const SizedBox(height: 16),

                    // Active Roles
                    Text(
                      'Your Roles',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildRolesSection(theme, user),
                    const SizedBox(height: 16),

                    // Verification Level
                    Text(
                      'Verification',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildVerificationSection(theme, ref.read(authStateProvider).valueOrNull),
                    const SizedBox(height: 16),

                    // Quick Stats
                    Text(
                      'Activity',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildStatsSection(theme, user),
                    const SizedBox(height: 16),

                    Text(
                      'Marketplace',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildMarketplaceActions(theme),
                    const SizedBox(height: 16),

                    // Settings
                    Text(
                      'Settings',
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildSettingsSection(theme),
                    const SizedBox(height: 16),

                    // Add More Roles
                    _buildAddRolesButton(theme),
                    const SizedBox(height: 24),

                    // Logout
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          await ref.read(authRepositoryProvider).signOut();
                          if (mounted) context.go('/login');
                        },
                        icon: const Icon(Icons.logout, color: Colors.red),
                        label: const Text(
                          'Logout',
                          style: TextStyle(color: Colors.red),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.all(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Error loading profile')),
      ),
    );
  }

  Widget _buildCompleteProfileCard(ThemeData theme) {
    final completionState = ref.watch(profileCompletionProvider);
    final progress = completionState.percentage;
    final percentText = '${(progress * 100).round()}%';
    final badge = completionState.badge;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (badge != ProfileBadge.none)
                  Text(badge.emoji, style: const TextStyle(fontSize: 20))
                else
                  const Icon(Icons.verified_user_outlined, color: Colors.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        progress >= 1.0 ? 'Profile Complete!' : 'Complete your profile',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (badge != ProfileBadge.none)
                        Text(
                          badge.label,
                          style: TextStyle(
                            fontSize: 12,
                            color: _badgeColor(badge),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: progress >= 1.0 ? Colors.green.shade50 : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    percentText,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: progress >= 1.0 ? Colors.green : Colors.grey.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: Colors.grey.shade200,
                color: progress >= 1.0 ? Colors.green : WeAfricaTheme.accent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              progress >= 1.0
                  ? 'Your profile is complete. You have earned the ${badge.label} badge!'
                  : '${completionState.completedCount}/${completionState.totalCount} steps completed. Build trust with buyers, sellers, employers and service providers.',
              style: TextStyle(fontSize: 13, color: progress >= 1.0 ? Colors.green.shade700 : Colors.grey),
            ),
            const SizedBox(height: 12),
            // Show completion checklist
            ...completionState.steps.map((step) {
              final done = step.isComplete(
                ref.read(currentUserProvider) ?? _dummyUser(),
              );
              return _profileCheckItem(
                icon: _iconForName(step.icon),
                label: step.label,
                done: done,
                route: done ? null : step.route,
                theme: theme,
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _profileCheckItem({
    required IconData icon,
    required String label,
    required bool done,
    String? route,
    required ThemeData theme,
  }) {
    return InkWell(
      onTap: route == null
          ? null
          : () => context.push(route),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          children: [
            Icon(
              done ? Icons.check_circle : Icons.circle_outlined,
              size: 18,
              color: done ? Colors.green : Colors.grey.shade400,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: done ? theme.colorScheme.onSurface : Colors.grey.shade600,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
              ),
            ),
            if (!done && route != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: WeAfricaTheme.accent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Text(
                  'Complete now',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: WeAfricaTheme.accent,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Color _badgeColor(ProfileBadge badge) {
    switch (badge) {
      case ProfileBadge.basicVerified:
        return Colors.green;
      case ProfileBadge.verifiedSeller:
        return Colors.blue;
      case ProfileBadge.proSeller:
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _iconForName(String name) {
    switch (name) {
      case 'photo_camera': return Icons.photo_camera;
      case 'badge': return Icons.badge;
      case 'phone_android': return Icons.phone_android;
      case 'email': return Icons.email;
      case 'location_on': return Icons.location_on;
      case 'verified_user': return Icons.verified_user;
      case 'business': return Icons.business;
      case 'home_work': return Icons.home_work;
      case 'storefront': return Icons.storefront;
      case 'schedule': return Icons.schedule;
      case 'inventory': return Icons.inventory;
      case 'account_balance_wallet': return Icons.account_balance_wallet;
      default: return Icons.circle_outlined;
    }
  }

  WeAfricaUser _dummyUser() {
    return WeAfricaUser(
      uid: '',
      phoneNumber: '',
      createdAt: DateTime.now(),
    );
  }

  Widget _buildVerificationBadge(ThemeData theme) {
    final user = ref.read(authStateProvider).valueOrNull;
    // verificationLevel itself is never written anywhere in the app (checked:
    // no code sets it above its default of 0), so deriving the badge from it
    // meant every single user always showed "New User" regardless of what
    // they'd actually verified. Derive from the real flags instead, which are
    // now genuinely set by admin approval (see admin_repository_impl.dart).
    final level = user == null
        ? 0
        : user.premiumTrusted
            ? 4
            : user.businessVerified
                ? 3
                : user.idVerified
                    ? 2
                    : user.phoneNumber.isNotEmpty
                        ? 1
                        : 0;
    final (emoji, label, color) = switch (level) {
      4 => ('💎', 'Premium Trusted', Colors.purple),
      3 => ('🏢', 'Business Verified', Colors.orange),
      2 => ('🛡️', 'ID Verified', Colors.blue),
      1 => ('📱', 'Phone Verified', Colors.green),
      _ => ('🆕', 'New User', Colors.grey),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        '$emoji $label',
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildRolesSection(ThemeData theme, WeAfricaUser? user) {
    final activeRoles = user?.activeRoles ?? const ['buyer'];
    bool isActive(String role) => activeRoles.contains(role);
    final roles = <_RoleInfo>[
      _RoleInfo(
        'Buyer',
        'Browse & buy products',
        Icons.shopping_bag,
        Colors.blue,
        true,
      ),
      _RoleInfo(
        'Seller',
        'Sell products',
        Icons.store,
        Colors.green,
        (user?.role.canSell ?? false) || isActive('seller'),
      ),
      _RoleInfo(
        'Employer',
        'Hire talent',
        Icons.business,
        Colors.deepPurple,
        isActive('employer'),
      ),
      _RoleInfo('Job Seeker', 'Find work', Icons.work, Colors.orange, isActive('job_seeker')),
      _RoleInfo(
        'Service Provider',
        'Offer services',
        Icons.engineering,
        Colors.teal,
        isActive('service_provider'),
      ),
      _RoleInfo('Driver', 'Deliver', Icons.local_shipping, Colors.brown, isActive('driver')),
      _RoleInfo(
        'Creator',
        'Create content',
        Icons.videocam,
        Colors.pink,
        isActive('creator'),
      ),
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: roles
          .map(
            (r) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: r.active
                    ? r.color.withValues(alpha: 0.1)
                    : Colors.grey.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: r.active
                      ? r.color.withValues(alpha: 0.3)
                      : Colors.grey.shade200,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    r.icon,
                    size: 16,
                    color: r.active ? r.color : Colors.grey,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    r.label,
                    style: TextStyle(
                      fontSize: 11,
                      color: r.active ? r.color : Colors.grey,
                      fontWeight: r.active
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildVerificationSection(ThemeData theme, WeAfricaUser? user) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _verificationRow(
              Icons.phone_android,
              'Phone Verified',
              (user?.phoneNumber ?? '').isNotEmpty,
              theme,
            ),
            const Divider(height: 1),
            _verificationRow(
              Icons.badge,
              'ID Verification',
              user?.idVerified ?? false,
              theme,
              route: '/id-verification',
            ),
            const Divider(height: 1),
            _verificationRow(
              Icons.business_center,
              'Business Verification',
              user?.businessVerified ?? false,
              theme,
              route: '/business-verification',
            ),
            const Divider(height: 1),
            _verificationRow(
              Icons.verified_user,
              'Premium Trusted',
              user?.premiumTrusted ?? false,
              theme,
              route: '/premium-trusted',
            ),
          ],
        ),
      ),
    );
  }

  Widget _verificationRow(
    IconData icon,
    String label,
    bool done,
    ThemeData theme, {
    String? route,
  }) {
    return InkWell(
      onTap: route == null ? null : () => context.push(route),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: done ? Colors.green : Colors.grey),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: done ? theme.colorScheme.onSurface : Colors.grey,
                ),
              ),
            ),
            Icon(
              done ? Icons.check_circle : Icons.arrow_forward_ios,
              size: 16,
              color: done ? Colors.green : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsSection(ThemeData theme, WeAfricaUser? user) {
    final ordersAsync = ref.watch(buyerOrdersProvider);
    final productsAsync = user != null
        ? ref.watch(sellerProductsProvider(user.uid))
        : const AsyncValue<List<dynamic>>.data([]);
    final reviewsAsync = ref.watch(myReviewsProvider);
    return Row(
      children: [
        _statCard('${ordersAsync.valueOrNull?.length ?? 0}', 'Orders', Icons.receipt, Colors.blue, theme),
        const SizedBox(width: 8),
        _statCard('${productsAsync.valueOrNull?.length ?? 0}', 'Products', Icons.inventory, Colors.green, theme),
        const SizedBox(width: 8),
        _statCard('${reviewsAsync.valueOrNull?.length ?? 0}', 'Reviews', Icons.star, Colors.amber, theme),
      ],
    );
  }

  Widget _statCard(
    String value,
    String label,
    IconData icon,
    Color color,
    ThemeData theme,
  ) {
    return Expanded(
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(height: 4),
              Text(
                value,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                label,
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMarketplaceActions(ThemeData theme) {
    final items = [
      _ActionInfo('My Ads', Icons.campaign, '/seller', Colors.green),
      _ActionInfo('Orders', Icons.receipt_long, '/orders', Colors.blue),
      _ActionInfo(
        'Wallet',
        Icons.account_balance_wallet,
        '/wallet',
        Colors.orange,
      ),
      _ActionInfo('Chats', Icons.chat_bubble_outline, '/chats', Colors.purple),
      _ActionInfo(
        'Saved Items',
        Icons.favorite_border,
        '/saved-items',
        Colors.red,
      ),
      _ActionInfo('Reviews', Icons.star_border, '/reviews', Colors.amber),
      _ActionInfo(
        'Offer a Service',
        Icons.engineering,
        '/services/my-listings',
        Colors.teal,
      ),
      _ActionInfo(
        'Service Bookings',
        Icons.event_available,
        '/services/my-bookings',
        Colors.indigo,
      ),
      _ActionInfo(
        'Employer Dashboard',
        Icons.business_center,
        '/employer',
        Colors.deepPurple,
      ),
      _ActionInfo(
        'My Job Applications',
        Icons.work_history,
        '/my-applications',
        Colors.brown,
      ),
      _ActionInfo(
        'Driver Dashboard',
        Icons.local_shipping,
        '/drivers/dashboard',
        Colors.cyan,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.8,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemBuilder: (context, index) {
        final item = items[index];

        return InkWell(
          onTap: () => context.push(item.route),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              color: item.color.withValues(alpha: 0.06),
            ),
            child: Row(
              children: [
                Icon(item.icon, color: item.color, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right, size: 18, color: Colors.grey),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSettingsSection(ThemeData theme) {
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.language),
          title: const Text('Language'),
          subtitle: const Text('English'),
          trailing: const Icon(Icons.chevron_right, size: 18),
          dense: true,
          onTap: () => context.push('/language'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        ListTile(
          leading: const Icon(Icons.dark_mode),
          title: const Text('Dark Mode'),
          trailing: Switch(
            value: ref.watch(themeModeProvider) == ThemeMode.dark,
            onChanged: (value) => ref.read(themeModeProvider.notifier).setThemeMode(
                value ? ThemeMode.dark : ThemeMode.light),
          ),
          dense: true,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        ListTile(
          leading: const Icon(Icons.notifications),
          title: const Text('Notifications'),
          trailing: const Icon(Icons.chevron_right, size: 18),
          dense: true,
          onTap: () => context.push('/notifications'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        ListTile(
          leading: const Icon(Icons.lock),
          title: const Text('Privacy & Security'),
          trailing: const Icon(Icons.chevron_right, size: 18),
          dense: true,
          onTap: () => context.push('/privacy-security'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        ListTile(
          leading: const Icon(Icons.help),
          title: const Text('Help & Support'),
          trailing: const Icon(Icons.chevron_right, size: 18),
          dense: true,
          onTap: () => context.push('/help-support'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ],
    );
  }

  Widget _buildAddRolesButton(ThemeData theme) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => context.push('/role-selection'),
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('Add / Change Roles'),
        style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(12)),
      ),
    );
  }
}

class _ActionInfo {
  final String label;
  final IconData icon;
  final String route;
  final Color color;
  const _ActionInfo(this.label, this.icon, this.route, this.color);
}

class _RoleInfo {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool active;
  const _RoleInfo(
    this.label,
    this.subtitle,
    this.icon,
    this.color,
    this.active,
  );
}
