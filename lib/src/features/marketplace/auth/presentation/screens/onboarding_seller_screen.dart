import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';

/// Lightweight seller onboarding — 30 seconds
class OnboardingSellerScreen extends ConsumerStatefulWidget {
  const OnboardingSellerScreen({super.key});
  @override
  ConsumerState<OnboardingSellerScreen> createState() =>
      _OnboardingSellerScreenState();
}

class _OnboardingSellerScreenState
    extends ConsumerState<OnboardingSellerScreen> {
  final _shopCtrl = TextEditingController();
  final _typeCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  String _country = 'MW';
  bool _loading = false;

  @override
  void dispose() {
    _shopCtrl.dispose();
    _typeCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Set Up Your Shop'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.store, size: 48, color: Colors.green),
              const SizedBox(height: 16),
              Text(
                'Tell us about your business',
                style: theme.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              Text(
                'You can add more details later',
                style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _shopCtrl,
                decoration: const InputDecoration(
                  labelText: 'Shop / Business Name',
                  hintText: 'Malawi Crafts',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.store),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _typeCtrl,
                decoration: const InputDecoration(
                  labelText: 'Business Type',
                  hintText: 'Fashion, Electronics, Food...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _cityCtrl,
                decoration: const InputDecoration(
                  labelText: 'City',
                  hintText: 'Lilongwe',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_city),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                    isExpanded: true,
                initialValue: _country,
                decoration: const InputDecoration(
                  labelText: 'Country',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'MW', child: Text('🇲🇼 Malawi')),
                  DropdownMenuItem(
                    value: 'ZA',
                    child: Text('🇿🇦 South Africa'),
                  ),
                  DropdownMenuItem(value: 'NG', child: Text('🇳🇬 Nigeria')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _country = v);
                },
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _loading
                    ? null
                    : () async {
                        setState(() => _loading = true);
                        try {
                          final repo = ref.read(authRepositoryProvider);
                          await repo.activateRole(
                            'seller',
                            profileData: {
                              'shop_name': _shopCtrl.text,
                              'business_type': _typeCtrl.text,
                              'city': _cityCtrl.text,
                              'country_code': _country,
                            },
                          );
                          await repo.updateProfile(countryCode: _country);
                          if (mounted) context.go('/seller');
                        } catch (e) {
                          debugPrint('SELLER_ONBOARDING_ERROR: $e');
                          if (mounted) {
                            setState(() => _loading = false);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not set up shop: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        }
                      },
                icon: const Icon(Icons.check),
                label: const Text('Start Selling'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
