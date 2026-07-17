import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final auth = ref.watch(authStateProvider);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Settings'),
      ),
      body: auth.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(child: Text('Unable to load settings')),
        data: (user) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (user != null)
              Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundImage:
                        user.photoUrl != null && user.photoUrl!.isNotEmpty
                        ? NetworkImage(user.photoUrl!)
                        : null,
                    child: user.photoUrl == null || user.photoUrl!.isEmpty
                        ? Text((user.displayName ?? 'U')[0])
                        : null,
                  ),
                  title: Text(user.displayName ?? 'User'),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (user.email != null) Text(user.email!),
                      if (user.phoneNumber.isNotEmpty) Text(user.phoneNumber),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            _sectionTitle(theme, 'Account'),
            _tile(
              context,
              Icons.person_outline,
              'Profile',
              'View and manage your account',
              () => context.push('/profile'),
            ),
            _tile(
              context,
              Icons.verified_user_outlined,
              'Verification',
              'ID, business and trust level',
              () => context.push('/privacy-security'),
            ),
            _tile(
              context,
              Icons.security_outlined,
              'Privacy & Security',
              'Password, login and account safety',
              () => context.push('/privacy-security'),
            ),

            const SizedBox(height: 16),
            _sectionTitle(theme, 'Marketplace'),
            _tile(
              context,
              Icons.language,
              'Language',
              'Choose app language',
              () => context.push('/language'),
            ),
            _tile(
              context,
              Icons.location_on_outlined,
              'Location',
              'Country, city and nearby feed',
              () => context.push('/location-settings'),
            ),
            _tile(
              context,
              Icons.notifications_outlined,
              'Notifications',
              'Orders, messages and promotions',
              () => context.push('/notifications'),
            ),
            _tile(
              context,
              Icons.payments_outlined,
              'Payments & Wallet',
              'Mobile money, payouts and balance',
              () => context.push('/wallet'),
            ),
            _tile(
              context,
              Icons.work_outline,
              'Find Jobs',
              'Browse available jobs',
              () => context.push('/jobs'),
            ),
            _tile(
              context,
              Icons.business_center_outlined,
              'Employer Dashboard',
              'Manage your job posts',
              () => context.push('/employer'),
            ),
            _tile(
              context,
              Icons.add_business_outlined,
              'Create / Post Job',
              'Post a new job vacancy',
              () => context.push('/employer/post-job'),
            ),

            const SizedBox(height: 16),
            _sectionTitle(theme, 'Services'),
            _tile(
              context,
              Icons.storefront_outlined,
              'Offer a Service',
              'Set up your provider profile & listings',
              () => context.push('/services/my-listings'),
            ),
            _tile(
              context,
              Icons.event_available_outlined,
              'My Bookings',
              'Services you\'ve booked or received',
              () => context.push('/services/my-bookings'),
            ),
            _tile(
              context,
              Icons.business_outlined,
              'My Business Profile',
              'Set up your public business page',
              () => context.push('/business/edit'),
            ),
            _tile(
              context,
              Icons.travel_explore_outlined,
              'Business Directory',
              'Browse local businesses',
              () => context.push('/business-directory'),
            ),

            const SizedBox(height: 16),
            _sectionTitle(theme, 'Legal & Privacy'),
            _tile(
              context,
              Icons.description_outlined,
              'Terms of Service',
              'Legal terms and conditions',
              () => context.push('/terms-of-service'),
            ),
            _tile(
              context,
              Icons.privacy_tip_outlined,
              'Privacy Policy',
              'How we handle your data',
              () => context.push('/privacy-policy'),
            ),
            _tile(
              context,
              Icons.delete_forever,
              'Delete Account',
              'Permanently delete your data',
              () => context.push('/delete-account'),
            ),

            const SizedBox(height: 16),
            _sectionTitle(theme, 'Support'),
            _tile(
              context,
              Icons.help_outline,
              'Help & Support',
              'Get help using WeAfrica',
              () => context.push('/help-support'),
            ),
            _tile(
              context,
              Icons.report_outlined,
              'Report a Problem',
              'Fraud, unsafe sellers or app issues',
              () => context.push('/help-support'),
            ),
            _tile(
              context,
              Icons.info_outline,
              'About WeAfrica',
              'Version and app info',
              () => context.push('/about-weafrica'),
            ),

            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authRepositoryProvider).signOut();
                if (context.mounted) context.go('/login');
              },
              icon: const Icon(Icons.logout, color: Colors.red),
              label: const Text('Logout', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(ThemeData theme, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 0,
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
