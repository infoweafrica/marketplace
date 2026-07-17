import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/shared_widgets/loading_button.dart';
import '../../domain/entities/delivery_entities.dart';
import '../providers/delivery_provider.dart';

class BecomeDriverScreen extends ConsumerStatefulWidget {
  const BecomeDriverScreen({super.key});

  @override
  ConsumerState<BecomeDriverScreen> createState() => _BecomeDriverScreenState();
}

class _BecomeDriverScreenState extends ConsumerState<BecomeDriverScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _licenseCtrl = TextEditingController();
  String _vehicleType = VehicleTypes.all.first.key;
  bool _isSubmitting = false;
  String? _error;
  bool _loadedExisting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _plateCtrl.dispose();
    _licenseCtrl.dispose();
    super.dispose();
  }

  void _prefill(DriverProfile p) {
    if (_loadedExisting) return;
    _loadedExisting = true;
    _nameCtrl.text = p.name;
    _phoneCtrl.text = p.phoneNumber;
    _plateCtrl.text = p.vehiclePlate;
    _licenseCtrl.text = p.licenseNumber;
    _vehicleType = p.vehicleType;
  }

  Future<void> _submit(String userId, String? email) async {
    if (_nameCtrl.text.trim().isEmpty || _phoneCtrl.text.trim().isEmpty || _licenseCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in your name, phone number, and license number.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await ref.read(deliveryRepositoryProvider).createOrUpdateDriverProfile(userId, {
        'name': _nameCtrl.text.trim(),
        'phone_number': _phoneCtrl.text.trim(),
        'email': email,
        'vehicle_type': _vehicleType,
        'vehicle_plate': _plateCtrl.text.trim(),
        'license_number': _licenseCtrl.text.trim(),
      });
      // The driver profile itself lives in the `drivers` table (above), not
      // the role system's `driver_profiles` stub — this call is only to
      // register 'driver' in user_roles/users.role so the rest of the app's
      // role-based UI knows this account has activated it. No profileData is
      // passed since there's nothing useful to persist to a dead table.
      try {
        await ref.read(authRepositoryProvider).activateRole('driver');
      } catch (_) {}
      ref.invalidate(myDriverProfileProvider(userId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Driver profile saved!'), backgroundColor: Colors.green),
      );
      context.pop();
    } catch (e) {
      setState(() => _error = 'Failed to save profile: $e');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please sign in first.')));
    }
    final profileAsync = ref.watch(myDriverProfileProvider(user.uid));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        title: const Text('Driver Profile'),
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (existing) {
          if (existing != null) _prefill(existing);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (existing != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(children: [
                      Icon(
                        existing.isActive ? Icons.verified : Icons.hourglass_top,
                        color: existing.isActive ? Colors.green : Colors.orange,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        existing.isActive ? 'Approved to deliver' : 'Pending approval',
                        style: TextStyle(
                          color: existing.isActive ? Colors.green : Colors.orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ]),
                  ),
                TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: 'Full Name *', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 12),
                TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: 'Phone Number *', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                    isExpanded: true,
                  initialValue: _vehicleType,
                  decoration: InputDecoration(labelText: 'Vehicle Type', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: VehicleTypes.all.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                  onChanged: (v) => setState(() => _vehicleType = v ?? _vehicleType),
                ),
                const SizedBox(height: 12),
                TextField(controller: _plateCtrl, decoration: InputDecoration(labelText: 'Vehicle Plate Number', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 12),
                TextField(controller: _licenseCtrl, decoration: InputDecoration(labelText: 'Driving License Number *', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 20),
                LoadingButton(
                  isLoading: _isSubmitting,
                  onPressed: () => _submit(user.uid, user.email),
                  label: existing == null ? 'Apply to Drive' : 'Save Changes',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
