import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';

/// Welcome screen after signup — user picks what they want to do
class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});
  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  bool _loading = false;

  static const _activities = [
    _ActivityCard(
      'Shop',
      'Browse & buy products',
      Icons.shopping_bag,
      Colors.blue,
      '/',
    ),
    _ActivityCard(
      'Sell',
      'Start selling products',
      Icons.store,
      Colors.green,
      '/onboarding/seller',
    ),
    _ActivityCard(
      'Hire',
      'Post jobs & hire talent',
      Icons.business,
      Colors.deepPurple,
      '/onboarding/employer',
    ),
    _ActivityCard(
      'Sell Property',
      'List houses & land',
      Icons.home_work,
      Colors.indigo,
      '/onboarding/property-agent',
    ),
    _ActivityCard(
      'Sell Vehicles',
      'List cars & motorcycles',
      Icons.directions_car,
      Colors.redAccent,
      '/onboarding/vehicle-dealer',
    ),
    _ActivityCard(
      'Find Job',
      'Browse & apply for jobs',
      Icons.work,
      Colors.orange,
      '/onboarding/job-seeker',
    ),
    _ActivityCard(
      'Offer Service',
      'List your services',
      Icons.engineering,
      Colors.teal,
      '/onboarding/service',
    ),
    _ActivityCard(
      'Drive',
      'Deliver with WeAfrica',
      Icons.local_shipping,
      Colors.brown,
      '/onboarding/driver',
    ),
    _ActivityCard(
      'Create Content',
      'Sell through videos & live',
      Icons.videocam,
      Colors.pink,
      '/onboarding/creator',
    ),
    _ActivityCard(
      'Browse All',
      'Just look around first',
      Icons.explore,
      Colors.grey,
      '/',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(),
              Icon(Icons.public, size: 64, color: theme.colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                'Welcome to WeAfrica',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'What would you like to do?',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.3,
                  children: _activities
                      .map((a) => _buildCard(theme, a))
                      .toList(),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'You can add more roles later',
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(ThemeData theme, _ActivityCard activity) {
    return GestureDetector(
      onTap: _loading ? null : () => _handleSelection(activity),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: activity.color.withValues(alpha: 0.3)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(activity.icon, size: 36, color: activity.color),
              const SizedBox(height: 8),
              Text(
                activity.label,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: activity.color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                activity.subtitle,
                style: TextStyle(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleSelection(_ActivityCard activity) async {
    setState(() => _loading = true);
    try {
      final repo = ref.read(authRepositoryProvider);

      // Map the activity label to the role string
      final roleMapping = <String, String>{
        'Shop': 'buyer',
        'Browse All': 'buyer',
        'Sell': 'seller',
        'Hire': 'employer',
        'Sell Property': 'property_agent',
        'Sell Vehicles': 'vehicle_dealer',
        'Find Job': 'job_seeker',
        'Offer Service': 'service_provider',
        'Drive': 'driver',
        'Create Content': 'creator',
      };

      final role = roleMapping[activity.label] ?? 'buyer';

      // Activate the selected role (no forced buyer-first)
      await repo.activateRole(role);

      debugPrint(
        'ROLE_SELECTION: selected=$role, label=${activity.label}, target=${activity.route}',
      );
      if (!mounted) return;


      if (!mounted) return;

      // Route based on selected role
      switch (role) {
        case 'seller':
          context.go('/onboarding/seller');
          break;
        case 'employer':
          context.go('/onboarding/employer');
          break;
        case 'property_agent':
          context.go('/onboarding/property-agent');
          break;
        case 'vehicle_dealer':
          context.go('/onboarding/vehicle-dealer');
          break;
        case 'job_seeker':
          context.go('/onboarding/job-seeker');
          break;
        case 'service_provider':
          context.go('/onboarding/service');
          break;
        case 'driver':
          context.go('/onboarding/driver');
          break;
        case 'creator':
          context.go('/onboarding/creator');
          break;
        default:
          context.go('/');
      }
    } catch (_) {
      if (mounted) context.go(activity.route);
    }
  }
}

class _ActivityCard {
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String route;
  const _ActivityCard(
    this.label,
    this.subtitle,
    this.icon,
    this.color,
    this.route,
  );
}
