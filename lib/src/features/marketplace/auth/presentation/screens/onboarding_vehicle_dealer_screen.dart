import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';

class OnboardingVehicleDealerScreen extends ConsumerStatefulWidget {
  const OnboardingVehicleDealerScreen({super.key});
  @override
  ConsumerState<OnboardingVehicleDealerScreen> createState() =>
      _OnboardingVehicleDealerScreenState();
}

class _OnboardingVehicleDealerScreenState
    extends ConsumerState<OnboardingVehicleDealerScreen> {
  final _nameCtrl = TextEditingController();
  final _licenseCtrl = TextEditingController();
  final _yearsCtrl = TextEditingController();
  String _businessType = 'independent';
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _licenseCtrl.dispose();
    _yearsCtrl.dispose();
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
        title: const Text('Sell Vehicles'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.directions_car, size: 48, color: Colors.redAccent),
              const SizedBox(height: 16),
              Text(
                'Tell us about your dealership',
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
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Dealership Name',
                  hintText: 'Auto Parts Malawi',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.store),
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
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _businessType,
                decoration: const InputDecoration(
                  labelText: 'Business Type',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'independent', child: Text('Independent Dealer')),
                  DropdownMenuItem(value: 'franchise', child: Text('Franchise')),
                  DropdownMenuItem(value: 'private_seller', child: Text('Private Seller')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _businessType = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _yearsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Years in Business (optional)',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.calendar_today),
                ),
                keyboardType: TextInputType.number,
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
                            'vehicle_dealer',
                            profileData: {
                              'dealership_name': _nameCtrl.text,
                              'license_number': _licenseCtrl.text,
                              'business_type': _businessType,
                              'years_in_business': int.tryParse(_yearsCtrl.text),
                            },
                          );
                          if (mounted) context.go('/vehicle-dealer');
                        } catch (e) {
                          if (mounted) {
                            setState(() {
                              _loading = false;
                              _error = 'Could not set up dealership: $e';
                            });
                          }
                        }
                      },
                icon: const Icon(Icons.check),
                label: const Text('List Your First Vehicle'),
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
