import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';

class OnboardingPropertyAgentScreen extends ConsumerStatefulWidget {
  const OnboardingPropertyAgentScreen({super.key});
  @override
  ConsumerState<OnboardingPropertyAgentScreen> createState() =>
      _OnboardingPropertyAgentScreenState();
}

class _OnboardingPropertyAgentScreenState
    extends ConsumerState<OnboardingPropertyAgentScreen> {
  final _agencyCtrl = TextEditingController();
  final _licenseCtrl = TextEditingController();
  final _yearsCtrl = TextEditingController();
  final _areasCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _agencyCtrl.dispose();
    _licenseCtrl.dispose();
    _yearsCtrl.dispose();
    _areasCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Sell Property'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.home_work, size: 48, color: Colors.indigo),
              const SizedBox(height: 16),
              Text(
                'Tell us about your agency',
                style: t.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              Text(
                'You can add more details later',
                style: t.textTheme.bodySmall?.copyWith(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _agencyCtrl,
                decoration: const InputDecoration(
                  labelText: 'Agency Name',
                  hintText: 'Blantyre Realty',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.home_work),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _licenseCtrl,
                decoration: const InputDecoration(
                  labelText: 'License Number (optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.badge),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _yearsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Years of Experience (optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _areasCtrl,
                decoration: const InputDecoration(
                  labelText: 'Service Areas (optional)',
                  hintText: 'Lilongwe, Blantyre',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.location_city),
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _loading
                    ? null
                    : () async {
                        setState(() {
                          _loading = true;
                          _error = null;
                        });
                        try {
                          await ref.read(authRepositoryProvider).activateRole(
                            'property_agent',
                            profileData: {
                              'agency_name': _agencyCtrl.text,
                              'license_number': _licenseCtrl.text,
                              'years_experience': int.tryParse(_yearsCtrl.text),
                              'service_areas': _areasCtrl.text,
                            },
                          );
                          if (mounted) context.go('/property-agent');
                        } catch (e) {
                          if (mounted) {
                            setState(() {
                              _loading = false;
                              _error = 'Could not set up agency: $e';
                            });
                          }
                        }
                      },
                icon: const Icon(Icons.check),
                label: const Text('List Your First Property'),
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
