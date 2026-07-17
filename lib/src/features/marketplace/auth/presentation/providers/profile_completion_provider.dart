import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';
import '../../domain/entities/user.dart';

/// Represents a single profile completion step
class ProfileStep {
  final String id;
  final String label;
  final String icon; // Material icon name for display
  final String? route; // Where to go to complete
  final bool Function(WeAfricaUser user) isComplete;

  const ProfileStep({
    required this.id,
    required this.label,
    required this.icon,
    this.route,
    required this.isComplete,
  });
}

/// All profile completion steps
final List<ProfileStep> kProfileSteps = [
  ProfileStep(
    id: 'profile_photo',
    label: 'Profile photo uploaded',
    icon: 'photo_camera',
    route: '/profile-photo',
    isComplete: _hasPhoto,
  ),
  ProfileStep(
    id: 'display_name',
    label: 'Display name added',
    icon: 'badge',
    route: '/profile',
    isComplete: _hasDisplayName,
  ),
  ProfileStep(
    id: 'phone_verified',
    label: 'Phone number verified',
    icon: 'phone_android',
    route: null,
    isComplete: _hasPhone,
  ),
  ProfileStep(
    id: 'email_added',
    label: 'Email added/verified',
    icon: 'email',
    route: null,
    isComplete: _hasEmail,
  ),
  ProfileStep(
    id: 'location_selected',
    label: 'Location/country selected',
    icon: 'location_on',
    route: '/location-settings',
    isComplete: _hasLocation,
  ),
  ProfileStep(
    id: 'id_verification',
    label: 'ID verification uploaded',
    icon: 'verified_user',
    route: '/id-verification',
    isComplete: _hasIdVerification,
  ),
  ProfileStep(
    id: 'business_name',
    label: 'Seller business name added',
    icon: 'business',
    route: '/business-verification',
    isComplete: _hasBusinessName,
  ),
  ProfileStep(
    id: 'business_address',
    label: 'Business address added',
    icon: 'home_work',
    route: '/business-verification',
    isComplete: _hasBusinessAddress,
  ),
  ProfileStep(
    id: 'store_banner',
    label: 'Store banner uploaded',
    icon: 'storefront',
    route: null,
    isComplete: _hasStoreBanner,
  ),
  ProfileStep(
    id: 'business_hours',
    label: 'Business hours added',
    icon: 'schedule',
    route: null,
    isComplete: _hasBusinessHours,
  ),
  ProfileStep(
    id: 'first_listing',
    label: 'First listing posted',
    icon: 'inventory',
    route: '/seller/add-product',
    isComplete: _hasFirstListing,
  ),
  ProfileStep(
    id: 'payment_wallet',
    label: 'Payment/wallet setup completed',
    icon: 'account_balance_wallet',
    route: '/wallet',
    isComplete: _hasWallet,
  ),
];

// ─── Step checkers ───

bool _hasPhoto(WeAfricaUser u) => u.photoUrl != null && u.photoUrl!.isNotEmpty;
bool _hasDisplayName(WeAfricaUser u) => u.displayName != null && u.displayName!.isNotEmpty;
bool _hasPhone(WeAfricaUser u) => u.phoneNumber.isNotEmpty;
bool _hasEmail(WeAfricaUser u) => u.email != null && u.email!.isNotEmpty;
bool _hasLocation(WeAfricaUser u) => u.countryCode.isNotEmpty && u.countryCode != 'MW';
bool _hasIdVerification(WeAfricaUser u) => u.idVerified || (u.nationalIdUrl != null && u.nationalIdUrl!.isNotEmpty);
bool _hasBusinessName(WeAfricaUser u) => u.businessName != null && u.businessName!.isNotEmpty;
bool _hasBusinessAddress(WeAfricaUser u) => u.businessAddress != null && u.businessAddress!.isNotEmpty;
bool _hasStoreBanner(WeAfricaUser u) => u.storeBannerUrl != null && u.storeBannerUrl!.isNotEmpty;
bool _hasBusinessHours(WeAfricaUser u) => u.businessHours != null && u.businessHours!.isNotEmpty;
bool _hasFirstListing(WeAfricaUser u) => u.totalListings > 0;
bool _hasWallet(WeAfricaUser u) => u.isVerified; // Seller verified badge = is_verified_seller mapping

/// Enum for badge levels
enum ProfileBadge {
  none('No Badge', '', 0),
  basicVerified('Basic Verified', '📱', 4),     // photo + phone + email + location
  verifiedSeller('Verified Seller', '🛡️', 7),    // basic + ID + business info + first listing
  proSeller('Pro Seller', '💎', 10);              // verified seller + successful sales/trust

  final String label;
  final String emoji;
  final int requiredSteps;

  const ProfileBadge(this.label, this.emoji, this.requiredSteps);

  static ProfileBadge fromCompletedSteps(int count) {
    if (count >= proSeller.requiredSteps) return proSeller;
    if (count >= verifiedSeller.requiredSteps) return verifiedSeller;
    if (count >= basicVerified.requiredSteps) return basicVerified;
    return none;
  }
}

/// Compute which steps are complete for a given user
class ProfileCompletionState {
  final List<ProfileStep> steps;
  final int completedCount;
  final int totalCount;
  final double percentage;
  final ProfileBadge badge;

  const ProfileCompletionState({
    required this.steps,
    required this.completedCount,
    required this.totalCount,
    required this.percentage,
    required this.badge,
  });
}

/// Provider that computes profile completion from the current user
final profileCompletionProvider = Provider<ProfileCompletionState>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return ProfileCompletionState(
      steps: [],
      completedCount: 0,
      totalCount: kProfileSteps.length,
      percentage: 0.0,
      badge: ProfileBadge.none,
    );
  }

  int completed = 0;
  for (final step in kProfileSteps) {
    if (step.isComplete(user)) completed++;
  }

  final pct = completed / kProfileSteps.length;
  final badge = ProfileBadge.fromCompletedSteps(completed);

  return ProfileCompletionState(
    steps: kProfileSteps,
    completedCount: completed,
    totalCount: kProfileSteps.length,
    percentage: pct,
    badge: badge,
  );
});

/// Provider that returns the percentage as a formatted string
final profileCompletionPercentProvider = Provider<String>((ref) {
  final state = ref.watch(profileCompletionProvider);
  return '${(state.percentage * 100).round()}%';
});

/// Provider that returns the current badge
final profileBadgeProvider = Provider<ProfileBadge>((ref) {
  return ref.watch(profileCompletionProvider).badge;
});