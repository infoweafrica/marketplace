import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/providers/theme_mode_provider.dart';
import 'core/constants/app_constants.dart';
import 'features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'features/marketplace/admin/presentation/screens/admin_dashboard_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_sellers_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_properties_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_products_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_moderation_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_fraud_reports_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_users_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_analytics_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_orders_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_payments_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_payouts_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_vehicles_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_jobs_ecosystem_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_verifications_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_categories_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_drivers_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_wallets_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_subscriptions_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_rewards_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_seller_growth_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_services_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_social_commerce_screen.dart';
import 'features/marketplace/admin/presentation/screens/admin_vat_tax_screen.dart';
import 'features/marketplace/auth/presentation/screens/login_screen.dart';
import 'features/marketplace/auth/presentation/screens/signup_screen.dart';
import 'features/marketplace/auth/presentation/screens/role_selection_screen.dart';
import 'features/marketplace/auth/presentation/screens/onboarding_seller_screen.dart';
import 'features/marketplace/auth/presentation/screens/onboarding_employer_screen.dart';
import 'features/marketplace/auth/presentation/screens/onboarding_property_agent_screen.dart';
import 'features/marketplace/auth/presentation/screens/onboarding_vehicle_dealer_screen.dart';
import 'features/marketplace/auth/presentation/screens/onboarding_job_seeker_screen.dart';
import 'features/marketplace/auth/presentation/screens/onboarding_service_screen.dart';
import 'features/marketplace/auth/presentation/screens/onboarding_driver_screen.dart';
import 'features/marketplace/auth/presentation/screens/onboarding_creator_screen.dart';
import 'features/marketplace/properties/domain/entities/property.dart';
import 'features/marketplace/properties/presentation/screens/property_agent_dashboard_screen.dart';
import 'features/marketplace/properties/presentation/screens/add_edit_property_screen.dart';
import 'features/marketplace/properties/presentation/screens/property_inquiries_screen.dart';
import 'features/marketplace/properties/presentation/screens/property_detail_screen.dart';
import 'features/marketplace/vehicles/domain/entities/vehicle.dart';
import 'features/marketplace/vehicles/presentation/screens/vehicle_dealer_dashboard_screen.dart';
import 'features/marketplace/vehicles/presentation/screens/add_edit_vehicle_screen.dart';
import 'features/marketplace/vehicles/presentation/screens/vehicle_inquiries_screen.dart';
import 'features/marketplace/vehicles/presentation/screens/vehicle_detail_screen.dart';
import 'features/marketplace/auth/presentation/screens/profile_screen.dart';
import 'features/marketplace/auth/presentation/screens/edit_profile_screen.dart';
import 'features/marketplace/auth/presentation/screens/settings_screen.dart';
import 'features/marketplace/auth/presentation/screens/trust/id_verification_screen.dart';
import 'features/marketplace/auth/presentation/screens/trust/business_verification_screen.dart';
import 'features/marketplace/auth/presentation/screens/trust/profile_photo_screen.dart';
import 'features/marketplace/auth/presentation/screens/settings_pages/privacy_security_screen.dart';
import 'features/marketplace/auth/presentation/screens/settings_pages/help_support_screen.dart';
import 'features/marketplace/auth/presentation/screens/settings_pages/about_weafrica_screen.dart';
import 'features/marketplace/auth/presentation/screens/settings_pages/terms_of_service_screen.dart';
import 'features/marketplace/auth/presentation/screens/settings_pages/privacy_policy_screen.dart';
import 'features/marketplace/auth/presentation/screens/settings_pages/delete_account_screen.dart';
import 'features/marketplace/auth/presentation/screens/settings_pages/location_settings_screen.dart';

import 'features/marketplace/buyer/presentation/screens/buyer_home_screen.dart';
import 'features/marketplace/seller/presentation/screens/seller_dashboard.dart';
import 'features/marketplace/seller/presentation/screens/add_product_screen.dart';
import 'features/marketplace/product/domain/entities/product.dart';
import 'features/marketplace/seller/presentation/screens/quick_sell_screen.dart';
import 'features/marketplace/product/presentation/screens/chat_screen.dart';
import 'features/marketplace/product/presentation/screens/product_detail_screen.dart';
import 'features/marketplace/product/presentation/screens/vehicles_screen.dart';
import 'features/marketplace/product/presentation/screens/property_screen.dart';
import 'features/marketplace/product/presentation/screens/services_screen.dart';
import 'features/marketplace/services/domain/entities/service_entities.dart';
import 'features/marketplace/services/presentation/screens/become_service_provider_screen.dart';
import 'features/marketplace/delivery/presentation/screens/become_driver_screen.dart';
import 'features/marketplace/delivery/presentation/screens/driver_dashboard_screen.dart';
import 'features/marketplace/services/presentation/screens/my_service_listings_screen.dart';
import 'features/marketplace/services/presentation/screens/add_service_listing_screen.dart';
import 'features/marketplace/services/presentation/screens/my_service_bookings_screen.dart';
import 'features/marketplace/services/presentation/screens/service_listing_detail_screen.dart';
import 'features/marketplace/business/presentation/screens/business_directory_screen.dart';
import 'features/marketplace/business/presentation/screens/business_profile_screen.dart';
import 'features/marketplace/business/presentation/screens/edit_business_profile_screen.dart';
import 'features/marketplace/services/presentation/screens/book_service_screen.dart';
import 'features/marketplace/product/presentation/screens/phones_tablets_screen.dart';
import 'features/marketplace/product/presentation/screens/baby_kids_screen.dart';
import 'features/marketplace/product/presentation/screens/home_garden_screen.dart';
import 'features/marketplace/product/presentation/screens/health_beauty_screen.dart';
import 'features/marketplace/product/presentation/screens/construction_screen.dart';
import 'features/marketplace/product/presentation/screens/events_screen.dart';
import 'features/marketplace/product/presentation/screens/pets_screen.dart';
import 'features/marketplace/product/presentation/screens/drivers_delivery_screen.dart';
import 'features/marketplace/product/presentation/screens/education_training_screen.dart';
import 'features/marketplace/product/presentation/screens/tourism_travel_screen.dart';
import 'features/marketplace/product/presentation/screens/wholesale_marketplace_screen.dart';
import 'features/marketplace/product/presentation/screens/local_manufacturers_screen.dart';
import 'features/marketplace/product/presentation/screens/local_businesses_screen.dart';
import 'features/marketplace/product/presentation/screens/creators_influencers_screen.dart';
import 'features/marketplace/product/presentation/screens/freelancers_screen.dart';
import 'features/marketplace/product/presentation/screens/mining_industrial_screen.dart';
import 'features/marketplace/product/presentation/screens/ngos_community_screen.dart';
import 'features/marketplace/product/presentation/screens/repairs_technicians_screen.dart';
import 'features/marketplace/product/presentation/screens/financial_services_screen.dart';
import 'features/marketplace/product/presentation/screens/electronics_screen.dart';
import 'features/marketplace/product/presentation/screens/fashion_screen.dart';
import 'features/marketplace/product/presentation/screens/categories_screen.dart';
import 'features/marketplace/product/presentation/screens/secondhand_screen.dart';
import 'features/marketplace/product/presentation/screens/b2b_screen.dart';
import 'features/marketplace/product/presentation/screens/agriculture_screen.dart';
import 'features/marketplace/cart/presentation/screens/cart_screen.dart';
import 'features/marketplace/checkout/presentation/screens/checkout_screen.dart';
import 'features/marketplace/checkout/presentation/screens/payment_screen.dart';
import 'features/marketplace/wallet/presentation/screens/wallet_screen.dart';
import 'features/marketplace/wallet/presentation/screens/seller_earnings_screen.dart';
import 'features/marketplace/wallet/presentation/screens/payment_methods_screen.dart';
import 'features/marketplace/wallet/presentation/screens/premium_trusted_screen.dart';
import 'features/marketplace/wallet/presentation/screens/withdraw_screen.dart';
import 'features/marketplace/orders/presentation/screens/orders_screen.dart';
import 'features/marketplace/saved/presentation/screens/saved_items_screen.dart';
import 'features/marketplace/reviews/presentation/screens/reviews_screen.dart';
import 'features/marketplace/notifications/presentation/screens/notifications_screen.dart';
import 'features/marketplace/jobs/presentation/screens/browse_jobs_screen.dart';
import 'features/marketplace/jobs/presentation/screens/employer_dashboard_screen.dart';
import 'features/marketplace/jobs/presentation/screens/employer_applicants_screen.dart';
import 'features/marketplace/jobs/presentation/screens/my_applications_screen.dart';
import 'features/marketplace/jobs/presentation/screens/post_job_screen.dart';
import 'features/marketplace/jobs/domain/entities/job.dart';
import 'features/marketplace/product/presentation/providers/language_provider.dart';
import 'features/marketplace/search/presentation/screens/search_screen.dart';
import 'theme.dart';

// GoRouter needs to re-run its redirect() whenever auth state changes (e.g.
// login/logout, or a role being activated), but it must NOT be torn down and
// rebuilt — a fresh GoRouter always starts at initialLocation, which snaps
// the app back to '/' mid-navigation. refreshListenable lets the *existing*
// router re-evaluate redirect() in place instead of recreating the router.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }
  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  // Watch the repository (stable instance), not authStateProvider — watching
  // the stream's decoded value here would rebuild this whole provider (and
  // thus construct a brand-new GoRouter) on every emission.
  final authRepo = ref.watch(authRepositoryProvider);
  ref.watch(languageProvider); // keep locale alive

  return GoRouter(
    initialLocation: '/',
    refreshListenable: GoRouterRefreshStream(authRepo.authStateChanges),
    redirect: (context, state) {
      final authState = ref.read(authStateProvider);
      final isAuthenticated = authState.valueOrNull != null;
      final user = authState.valueOrNull;
      final location = state.matchedLocation;

      // On cold start, authStateProvider is still AsyncLoading (Hive/Firebase
      // haven't resolved yet) when GoRouter runs its very first redirect, so
      // isAuthenticated is briefly false and this lands the user on /login.
      // Previously routerProvider watched authStateProvider directly, so the
      // whole GoRouter got torn down and rebuilt the moment auth resolved —
      // which incidentally re-ran redirect from scratch at initialLocation
      // and papered over this. Now that the router is a stable instance
      // (refreshListenable re-runs redirect in place instead of rebuilding —
      // see the routerProvider comment above), an authenticated user stuck on
      // /login needs to be explicitly bounced off it once auth resolves.
      if ((location == '/login' || location == '/signup') && isAuthenticated) {
        return (user?.role.isAdmin ?? false) ? '/admin' : '/';
      }

      // Public routes (no auth required)
      const publicRoutes = [
        '/login',
        '/signup',
        '/language',
        '/terms-of-service',
        '/privacy-policy',
        '/delete-account',
        '/about-weafrica',
        '/help-support',
      ];
      if (publicRoutes.contains(location)) return null;

      // Quick sell accessible from anywhere
      if (location == '/seller/quick-sell') return null;

      if (!isAuthenticated) return '/login';

      // Only admin gets auto-redirect to admin dashboard
      // All other roles stay on the buyer homepage — roles unlock features, not redirects
      if (location == '/' || location == '/role-selection') {
        if (user?.role.isAdmin ?? false) return '/admin';
      }

      // Admin screens are a separate, privileged surface — a signed-in buyer
      // or seller must never be able to reach them just by navigating there
      // directly (deep link, typed URL, programmatic context.go).
      if (location.startsWith('/admin') && !(user?.role.isAdmin ?? false)) {
        return '/';
      }

      return null;
    },
    routes: [
      GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
      GoRoute(path: '/categories', builder: (_, __) => const CategoriesScreen()),
      // ─── Auth ───
      GoRoute(path: '/login', name: 'login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/signup', name: 'signup', builder: (_, __) => const SignupScreen()),
      // ─── Profile ───
      GoRoute(path: '/profile', name: 'profile', builder: (_, __) => const ProfileScreen()),
      GoRoute(path: '/edit-profile', name: 'editProfile', builder: (_, __) => const EditProfileScreen()),
      GoRoute(path: '/settings', name: 'settings', builder: (_, __) => const SettingsScreen()),
      GoRoute(path: '/id-verification', name: 'idVerification', builder: (_, __) => const IdVerificationScreen()),
      GoRoute(path: '/business-verification', name: 'businessVerification', builder: (_, __) => const BusinessVerificationScreen()),
      GoRoute(path: '/profile-photo', name: 'profilePhoto', builder: (_, __) => const ProfilePhotoScreen()),
      // ─── Role Selection ───
      GoRoute(path: '/role-selection', name: 'role-selection', builder: (_, __) => const RoleSelectionScreen()),
      // ─── Onboarding Wizards ───
      GoRoute(path: '/onboarding/seller', builder: (_, __) => const OnboardingSellerScreen()),
      GoRoute(path: '/onboarding/employer', builder: (_, __) => const OnboardingEmployerScreen()),
      GoRoute(path: '/onboarding/property-agent', builder: (_, __) => const OnboardingPropertyAgentScreen()),
      GoRoute(path: '/onboarding/vehicle-dealer', builder: (_, __) => const OnboardingVehicleDealerScreen()),
      GoRoute(path: '/onboarding/job-seeker', builder: (_, __) => const OnboardingJobSeekerScreen()),
      GoRoute(path: '/onboarding/service', builder: (_, __) => const OnboardingServiceScreen()),
      GoRoute(path: '/onboarding/driver', builder: (_, __) => const OnboardingDriverScreen()),
      GoRoute(path: '/onboarding/creator', builder: (_, __) => const OnboardingCreatorScreen()),
      // ─── Admin ───
      GoRoute(path: '/admin', name: 'admin', builder: (_, __) => const AdminDashboardScreen()),
      GoRoute(path: '/admin/sellers', name: 'adminSellers', builder: (_, __) => const AdminSellersScreen()),
      GoRoute(path: '/admin/properties', name: 'adminProperties', builder: (_, __) => const AdminPropertiesScreen()),
      GoRoute(path: '/admin/products', name: 'adminProducts', builder: (_, __) => const AdminProductsScreen()),
      GoRoute(path: '/admin/moderation', name: 'adminModeration', builder: (_, __) => const AdminModerationScreen()),
      GoRoute(path: '/admin/fraud-reports', name: 'adminFraudReports', builder: (_, __) => const AdminFraudReportsScreen()),
      GoRoute(path: '/admin/users', name: 'adminUsers', builder: (_, __) => const AdminUsersScreen()),
      GoRoute(path: '/admin/analytics', name: 'adminAnalytics', builder: (_, __) => const AdminAnalyticsScreen()),
      GoRoute(path: '/admin/orders', name: 'adminOrders', builder: (_, __) => const AdminOrdersScreen()),
      GoRoute(path: '/admin/payments', name: 'adminPayments', builder: (_, __) => const AdminPaymentsScreen()),
      GoRoute(path: '/admin/payouts', name: 'adminPayouts', builder: (_, __) => const AdminPayoutsScreen()),
      GoRoute(path: '/admin/vehicles', name: 'adminVehicles', builder: (_, __) => const AdminVehiclesScreen()),
      GoRoute(path: '/admin/jobs', name: 'adminJobs', builder: (_, __) => const AdminJobsEcosystemScreen()),
      GoRoute(path: '/admin/verifications', name: 'adminVerifications', builder: (_, __) => const AdminVerificationsScreen()),
      GoRoute(path: '/admin/categories', name: 'adminCategories', builder: (_, __) => const AdminCategoriesScreen()),
      GoRoute(path: '/admin/drivers', name: 'adminDrivers', builder: (_, __) => const AdminDriversScreen()),
      GoRoute(path: '/admin/wallets', name: 'adminWallets', builder: (_, __) => const AdminWalletsScreen()),
      GoRoute(path: '/admin/subscriptions', name: 'adminSubscriptions', builder: (_, __) => const AdminSubscriptionsScreen()),
      GoRoute(path: '/admin/rewards', name: 'adminRewards', builder: (_, __) => const AdminRewardsScreen()),
      GoRoute(path: '/admin/seller-growth', name: 'adminSellerGrowth', builder: (_, __) => const AdminSellerGrowthScreen()),
      GoRoute(path: '/admin/services', name: 'adminServices', builder: (_, __) => const AdminServicesScreen()),
      GoRoute(path: '/admin/social-commerce', name: 'adminSocialCommerce', builder: (_, __) => const AdminSocialCommerceScreen()),
      GoRoute(path: '/admin/vat-tax', name: 'adminVatTax', builder: (_, __) => const AdminVatTaxScreen()),
      // ─── Buyer home ───
      GoRoute(path: '/', name: 'home', builder: (_, __) => const BuyerHomeScreen()),
      // ─── Language selection ───
      GoRoute(
        path: '/language',
        name: 'language',
        builder: (context, state) => Scaffold(
          appBar: AppBar(title: const Text('Select Language')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: AppConstants.supportedLanguages.entries
                .map((e) => ListTile(
                  title: Text(e.value),
                  subtitle: Text(e.key),
                  trailing: ref.read(languageProvider).languageCode == e.key
                      ? const Icon(Icons.check, color: Colors.green)
                      : null,
                  onTap: () {
                    ref.read(languageProvider.notifier).setLanguage(e.key);
                    context.canPop() ? context.pop() : context.go('/');
                  },
                ))
                .toList(),
          ),
        ),
      ),
      // ─── Seller ───
      GoRoute(path: '/seller', name: 'seller', builder: (_, __) => const SellerDashboardScreen()),
      GoRoute(path: '/seller/add-product', name: 'addProduct', builder: (_, state) => AddProductScreen(existingProduct: state.extra as Product?)),
      GoRoute(path: '/seller/quick-sell', name: 'quickSell', builder: (_, __) => const QuickSellScreen()),
      // ─── Category screens ───
      GoRoute(path: '/vehicles', name: 'vehicles', builder: (_, __) => const VehiclesScreen()),
      GoRoute(path: '/vehicles/:vehicleId', name: 'vehicleDetail', builder: (_, state) => VehicleDetailScreen(vehicleId: state.pathParameters['vehicleId']!)),
      GoRoute(path: '/property', name: 'property', builder: (_, __) => const PropertyScreen()),
      GoRoute(path: '/property/:propertyId', name: 'propertyDetail', builder: (_, state) => PropertyDetailScreen(propertyId: state.pathParameters['propertyId']!)),
      // ─── Property Agent ───
      GoRoute(path: '/property-agent', name: 'propertyAgent', builder: (_, __) => const PropertyAgentDashboardScreen()),
      GoRoute(path: '/property-agent/add-property', name: 'addProperty', builder: (_, state) => AddEditPropertyScreen(existingProperty: state.extra as Property?)),
      GoRoute(path: '/property-agent/properties/:propertyId/inquiries', name: 'propertyInquiries',
        builder: (_, state) => PropertyInquiriesScreen(propertyId: state.pathParameters['propertyId']!, propertyTitle: state.extra as String? ?? 'Property')),
      // ─── Vehicle Dealer ───
      GoRoute(path: '/vehicle-dealer', name: 'vehicleDealer', builder: (_, __) => const VehicleDealerDashboardScreen()),
      GoRoute(path: '/vehicle-dealer/add-vehicle', name: 'addVehicle', builder: (_, state) => AddEditVehicleScreen(existingVehicle: state.extra as Vehicle?)),
      GoRoute(path: '/vehicle-dealer/vehicles/:vehicleId/inquiries', name: 'vehicleInquiries',
        builder: (_, state) => VehicleInquiriesScreen(vehicleId: state.pathParameters['vehicleId']!, vehicleTitle: state.extra as String? ?? 'Vehicle')),
      GoRoute(path: '/services', name: 'services', builder: (_, __) => const ServicesScreen()),
      GoRoute(path: '/business-directory', name: 'businessDirectory', builder: (_, __) => const BusinessDirectoryScreen()),
      GoRoute(path: '/business/edit', name: 'editBusinessProfile', builder: (_, __) => const EditBusinessProfileScreen()),
      GoRoute(
        path: '/business/:id',
        name: 'businessProfile',
        builder: (context, state) => BusinessProfileScreen(sellerId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(path: '/services/become-provider', name: 'becomeServiceProvider', builder: (_, __) => const BecomeServiceProviderScreen()),
      GoRoute(path: '/services/my-listings', name: 'myServiceListings', builder: (_, __) => const MyServiceListingsScreen()),
      GoRoute(path: '/services/add-listing', name: 'addServiceListing', builder: (_, state) => AddServiceListingScreen(existingListing: state.extra as ServiceListing?)),
      GoRoute(path: '/services/my-bookings', name: 'myServiceBookings', builder: (_, __) => const MyServiceBookingsScreen()),
      GoRoute(path: '/drivers/become-driver', name: 'becomeDriver', builder: (_, __) => const BecomeDriverScreen()),
      GoRoute(path: '/drivers/dashboard', name: 'driverDashboard', builder: (_, __) => const DriverDashboardScreen()),
      GoRoute(
        path: '/services/:id',
        name: 'serviceListingDetail',
        builder: (context, state) => ServiceListingDetailScreen(listingId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/services/:id/book',
        name: 'bookService',
        builder: (context, state) => BookServiceScreen(listingId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(path: '/b2b', name: 'b2b', builder: (_, __) => const B2BScreen()),
      GoRoute(path: '/agriculture', name: 'agriculture', builder: (_, __) => const AgricultureScreen()),
      GoRoute(path: '/electronics', name: 'electronics', builder: (_, __) => const ElectronicsScreen()),
      GoRoute(path: '/fashion', name: 'fashion', builder: (_, __) => const FashionScreen()),
      GoRoute(path: '/secondhand', name: 'secondhand', builder: (_, __) => const SecondhandScreen()),
      GoRoute(path: '/phones-tablets', name: 'phones-tablets', builder: (_, __) => const PhonesTabletsScreen()),
      GoRoute(path: '/baby-kids', name: 'baby-kids', builder: (_, __) => const BabyKidsScreen()),
      GoRoute(path: '/home-garden', name: 'home-garden', builder: (_, __) => const HomeGardenScreen()),
      GoRoute(path: '/health-beauty', name: 'health-beauty', builder: (_, __) => const HealthBeautyScreen()),
      GoRoute(path: '/construction', name: 'construction', builder: (_, __) => const ConstructionScreen()),
      GoRoute(path: '/events', name: 'events', builder: (_, __) => const EventsScreen()),
      GoRoute(path: '/pets', name: 'pets', builder: (_, __) => const PetsScreen()),
      GoRoute(path: '/drivers-delivery', name: 'drivers-delivery', builder: (_, __) => const DriversDeliveryScreen()),
      GoRoute(path: '/education-training', name: 'education-training', builder: (_, __) => const EducationTrainingScreen()),
      GoRoute(path: '/tourism-travel', name: 'tourism-travel', builder: (_, __) => const TourismTravelScreen()),
      GoRoute(path: '/wholesale-marketplace', name: 'wholesale-marketplace', builder: (_, __) => const WholesaleMarketplaceScreen()),
      GoRoute(path: '/local-manufacturers', name: 'local-manufacturers', builder: (_, __) => const LocalManufacturersScreen()),
      GoRoute(path: '/local-businesses', name: 'localBusinesses', builder: (_, __) => const LocalBusinessesScreen()),
      GoRoute(path: '/creators-influencers', name: 'creators-influencers', builder: (_, __) => const CreatorsInfluencersScreen()),
      GoRoute(path: '/freelancers', name: 'freelancers', builder: (_, __) => const FreelancersScreen()),
      GoRoute(path: '/mining-industrial', name: 'mining-industrial', builder: (_, __) => const MiningIndustrialScreen()),
      GoRoute(path: '/ngos-community', name: 'ngos-community', builder: (_, __) => const NgosCommunityScreen()),
      GoRoute(path: '/repairs-technicians', name: 'repairs-technicians', builder: (_, __) => const RepairsTechniciansScreen()),
      GoRoute(path: '/financial-services', name: 'financial-services', builder: (_, __) => const FinancialServicesScreen()),
      // ─── Product detail ───
      GoRoute(
        path: '/product/:id',
        name: 'productDetail',
        builder: (context, state) => ProductDetailScreen(
          productId: state.pathParameters['id'] ?? '',
          shareRef: state.uri.queryParameters['ref'],
        ),
      ),
      // ─── Chat ───
      GoRoute(path: '/chats', name: 'chats', builder: (_, __) => const ChatListScreen()),
      GoRoute(
        path: '/chat/:id',
        name: 'chat',
        builder: (context, state) => ChatScreen(chatId: state.pathParameters['id'] ?? ''),
      ),
      // ─── Cart & Checkout ───
      GoRoute(path: '/cart', name: 'cart', builder: (_, __) => const CartScreen()),
      GoRoute(path: '/checkout', name: 'checkout', builder: (_, __) => const CheckoutScreen()),
      GoRoute(
        path: '/payment',
        name: 'payment',
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>? ?? {};
          return PaymentScreen(
            orderId: extra['orderId'] as String? ?? '',
            amount: extra['amount'] as double? ?? 0.0,
            currency: extra['currency'] as String? ?? 'MWK',
            sellerId: extra['sellerId'] as String?,
          );
        },
      ),
      // ─── Notifications ───
      GoRoute(path: '/notifications', name: 'notifications', builder: (_, __) => const NotificationsScreen()),
      // ─── Jobs ───
      GoRoute(path: '/jobs', name: 'jobs', builder: (_, __) => const BrowseJobsScreen()),
      GoRoute(path: '/my-applications', name: 'myApplications', builder: (_, __) => const MyApplicationsScreen()),
      GoRoute(path: '/employer', name: 'employer', builder: (_, __) => const EmployerDashboardScreen()),
      GoRoute(path: '/employer/post-job', name: 'postJob', builder: (_, state) => PostJobScreen(existingJob: state.extra as JobPost?)),
      GoRoute(
        path: '/employer/jobs/:jobId/applicants',
        name: 'employerApplicants',
        builder: (_, state) => EmployerApplicantsScreen(
          jobId: state.pathParameters['jobId']!,
          jobTitle: state.extra as String? ?? 'Job',
        ),
      ),
      // ─── Settings pages ───
      GoRoute(path: '/privacy-security', name: 'privacySecurity', builder: (_, __) => const PrivacySecurityScreen()),
      GoRoute(path: '/help-support', name: 'helpSupport', builder: (_, __) => const HelpSupportScreen()),
      GoRoute(path: '/about-weafrica', name: 'aboutWeAfrica', builder: (_, __) => const AboutWeAfricaScreen()),
      GoRoute(path: '/terms-of-service', name: 'termsOfService', builder: (_, __) => const TermsOfServiceScreen()),
      GoRoute(path: '/privacy-policy', name: 'privacyPolicy', builder: (_, __) => const PrivacyPolicyScreen()),
      GoRoute(path: '/delete-account', name: 'deleteAccount', builder: (_, __) => const DeleteAccountScreen()),
      GoRoute(path: '/location-settings', name: 'locationSettings', builder: (_, __) => const LocationSettingsScreen()),
      // ─── Profile Action Pages ───
      GoRoute(path: '/orders', name: 'orders', builder: (_, __) => const OrdersScreen()),
      GoRoute(path: '/wallet', name: 'wallet', builder: (_, __) => const WalletScreen()),
      GoRoute(path: '/saved', name: 'saved', builder: (_, __) => const SavedItemsScreen()),
      GoRoute(path: '/saved-items', name: 'savedItems', builder: (_, __) => const SavedItemsScreen()),
      GoRoute(path: '/reviews', name: 'reviews', builder: (_, __) => const ReviewsScreen()),
      GoRoute(path: '/seller-earnings', name: 'sellerEarnings', builder: (_, __) => const SellerEarningsScreen()),
      GoRoute(path: '/payment-methods', name: 'paymentMethods', builder: (_, __) => const PaymentMethodsScreen()),
      GoRoute(path: '/withdraw', name: 'withdraw', builder: (_, __) => const WithdrawScreen()),
      GoRoute(path: '/premium-trusted', name: 'premiumTrusted', builder: (_, __) => const PremiumTrustedScreen()),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page Not Found')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text('Page not found', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: () => context.go('/'), child: const Text('Go Home')),
          ],
        ),
      ),
    ),
  );
});

class WeAfricaApp extends ConsumerWidget {
  const WeAfricaApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: WeAfricaTheme.lightTheme,
      darkTheme: WeAfricaTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}