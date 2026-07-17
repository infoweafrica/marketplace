import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/constants/app_constants.dart';
import 'features/marketplace/admin/presentation/providers/admin_auth_provider.dart';
import 'features/marketplace/admin/presentation/screens/admin_analytics_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_categories_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_dashboard_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_drivers_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_fraud_reports_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_jobs_ecosystem_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_login_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_moderation_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_orders_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_payments_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_payouts_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_products_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_rewards_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_seller_growth_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_services_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_social_commerce_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_subscriptions_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_users_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_vat_tax_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_vehicles_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_verifications_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_wallets_screen.dart';
import 'features/marketplace/admin/presentation/screens/sellers/admin_sellers_screen.dart';
import 'theme.dart';

/// Web-only admin panel router
final adminRouterProvider = Provider<GoRouter>((ref) {
  final authNotifier = ValueNotifier<bool>(
    ref.read(adminAuthenticatedProvider),
  );
  ref.listen(adminAuthenticatedProvider, (_, next) {
    authNotifier.value = next;
  });

  return GoRouter(
    initialLocation: '/admin-login',
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final isAuthenticated = authNotifier.value;
      final location = state.matchedLocation;

      if (location == '/admin' && !isAuthenticated) return '/admin-login';
      if (location == '/admin-login' && isAuthenticated) return '/admin';
      return null;
    },
    routes: [
      GoRoute(path: '/', redirect: (_, __) => '/admin-login'),
      GoRoute(
        path: '/admin-login',
        name: 'adminLogin',
        builder: (_, __) => const AdminLoginScreen(),
      ),
      GoRoute(
        path: '/admin',
        name: 'admin',
        builder: (_, __) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/admin/sellers',
        name: 'adminSellers',
        builder: (_, __) => const AdminSellersScreen(),
      ),
      GoRoute(path: '/admin/products', name: 'adminProducts', builder: (_, __) => const AdminProductsScreen()),
      GoRoute(path: '/admin/moderation', name: 'adminModeration', builder: (_, __) => const AdminModerationScreen()),
      GoRoute(path: '/admin/orders', name: 'adminOrders', builder: (_, __) => const AdminOrdersScreen()),
      GoRoute(path: '/admin/users', name: 'adminUsers', builder: (_, __) => const AdminUsersScreen()),
      GoRoute(path: '/admin/analytics', name: 'adminAnalytics', builder: (_, __) => const AdminAnalyticsScreen()),
      GoRoute(path: '/admin/categories', name: 'adminCategories', builder: (_, __) => const AdminCategoriesScreen()),
      GoRoute(path: '/admin/drivers', name: 'adminDrivers', builder: (_, __) => const AdminDriversScreen()),
      GoRoute(path: '/admin/fraud-reports', name: 'adminFraudReports', builder: (_, __) => const AdminFraudReportsScreen()),
      GoRoute(path: '/admin/jobs', name: 'adminJobs', builder: (_, __) => const AdminJobsEcosystemScreen()),
      GoRoute(path: '/admin/payments', name: 'adminPayments', builder: (_, __) => const AdminPaymentsScreen()),
      GoRoute(path: '/admin/payouts', name: 'adminPayouts', builder: (_, __) => const AdminPayoutsScreen()),
      GoRoute(path: '/admin/rewards', name: 'adminRewards', builder: (_, __) => const AdminRewardsScreen()),
      GoRoute(path: '/admin/seller-growth', name: 'adminSellerGrowth', builder: (_, __) => const AdminSellerGrowthScreen()),
      GoRoute(path: '/admin/services', name: 'adminServices', builder: (_, __) => const AdminServicesScreen()),
      GoRoute(path: '/admin/social-commerce', name: 'adminSocialCommerce', builder: (_, __) => const AdminSocialCommerceScreen()),
      GoRoute(path: '/admin/subscriptions', name: 'adminSubscriptions', builder: (_, __) => const AdminSubscriptionsScreen()),
      GoRoute(path: '/admin/vat-tax', name: 'adminVatTax', builder: (_, __) => const AdminVatTaxScreen()),
      GoRoute(path: '/admin/vehicles', name: 'adminVehicles', builder: (_, __) => const AdminVehiclesScreen()),
      GoRoute(path: '/admin/verifications', name: 'adminVerifications', builder: (_, __) => const AdminVerificationsScreen()),
      GoRoute(path: '/admin/wallets', name: 'adminWallets', builder: (_, __) => const AdminWalletsScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Not Found')),
      body: Center(child: Text('Page not found: ${state.matchedLocation}')),
    ),
  );
});

class WeAfricaAdminApp extends ConsumerWidget {
  const WeAfricaAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(adminRouterProvider);

    return MaterialApp.router(
      title: '${AppConstants.appName} Admin',
      debugShowCheckedModeBanner: false,
      theme: WeAfricaTheme.lightTheme,
      darkTheme: WeAfricaTheme.darkTheme,
      routerConfig: router,
    );
  }
}