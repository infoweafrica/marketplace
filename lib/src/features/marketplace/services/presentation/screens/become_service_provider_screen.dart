import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/shared_widgets/loading_button.dart';
import '../../data/service_repository.dart';
import '../../domain/entities/service_entities.dart';
import '../providers/service_provider.dart';

class BecomeServiceProviderScreen extends ConsumerStatefulWidget {
  const BecomeServiceProviderScreen({super.key});

  @override
  ConsumerState<BecomeServiceProviderScreen> createState() => _BecomeServiceProviderScreenState();
}

class _BecomeServiceProviderScreenState extends ConsumerState<BecomeServiceProviderScreen> {
  final _businessNameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _hourlyRateCtrl = TextEditingController();
  final _dailyRateCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _experienceCtrl = TextEditingController();
  String _serviceType = ServiceTypes.all.first.key;
  String _availability = 'weekdays';
  bool _isSubmitting = false;
  String? _error;
  bool _loadedExisting = false;

  @override
  void dispose() {
    _businessNameCtrl.dispose();
    _descCtrl.dispose();
    _hourlyRateCtrl.dispose();
    _dailyRateCtrl.dispose();
    _locationCtrl.dispose();
    _experienceCtrl.dispose();
    super.dispose();
  }

  void _prefill(ServiceProfile p) {
    if (_loadedExisting) return;
    _loadedExisting = true;
    _serviceType = p.serviceType;
    _businessNameCtrl.text = p.businessName;
    _descCtrl.text = p.description;
    _hourlyRateCtrl.text = p.hourlyRate?.toStringAsFixed(0) ?? '';
    _dailyRateCtrl.text = p.dailyRate?.toStringAsFixed(0) ?? '';
    _locationCtrl.text = p.location;
    _experienceCtrl.text = p.experienceYears.toString();
    _availability = p.availability;
  }

  Future<void> _submit(String userId) async {
    if (_locationCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your service location.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      await ref.read(serviceRepositoryProvider).createOrUpdateProfile(userId, {
        'service_type': _serviceType,
        'business_name': _businessNameCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'hourly_rate': double.tryParse(_hourlyRateCtrl.text.trim()),
        'daily_rate': double.tryParse(_dailyRateCtrl.text.trim()),
        'location': _locationCtrl.text.trim(),
        'availability': _availability,
        'experience_years': int.tryParse(_experienceCtrl.text.trim()) ?? 0,
      });
      // The provider profile itself lives in `service_profiles` (above), not
      // the role system's `service_provider_profiles` stub — this call is
      // only to register 'service_provider' in user_roles/users.role.
      try {
        await ref.read(authRepositoryProvider).activateRole('service_provider');
      } catch (_) {}
      ref.invalidate(myServiceProfileProvider(userId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Provider profile saved!'), backgroundColor: Colors.green),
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
    final profileAsync = ref.watch(myServiceProfileProvider(user.uid));

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        title: const Text('Service Provider Profile'),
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
                if (existing?.isVerified == true)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Row(children: [
                      Icon(Icons.verified, color: Colors.green, size: 18),
                      SizedBox(width: 6),
                      Text('Verified provider', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600)),
                    ]),
                  ),
                DropdownButtonFormField<String>(
                    isExpanded: true,
                  initialValue: _serviceType,
                  decoration: InputDecoration(labelText: 'What service do you offer? *', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: ServiceTypes.all.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                  onChanged: (v) => setState(() => _serviceType = v ?? _serviceType),
                ),
                const SizedBox(height: 12),
                TextField(controller: _businessNameCtrl, decoration: InputDecoration(labelText: 'Business Name', hintText: 'e.g. Banda Plumbing Services', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 12),
                TextField(controller: _descCtrl, maxLines: 4, decoration: InputDecoration(labelText: 'Describe your experience & specialties', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: TextField(controller: _hourlyRateCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Hourly Rate', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
                  const SizedBox(width: 12),
                  Expanded(child: TextField(controller: _dailyRateCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Daily Rate', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
                ]),
                const SizedBox(height: 12),
                TextField(controller: _locationCtrl, decoration: InputDecoration(labelText: 'Location *', hintText: 'e.g. Blantyre', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                    isExpanded: true,
                  initialValue: _availability,
                  decoration: InputDecoration(labelText: 'Availability', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                  items: const [
                    DropdownMenuItem(value: 'weekdays', child: Text('Weekdays')),
                    DropdownMenuItem(value: 'weekends', child: Text('Weekends')),
                    DropdownMenuItem(value: 'always', child: Text('Always available')),
                    DropdownMenuItem(value: 'by_appointment', child: Text('By appointment')),
                  ],
                  onChanged: (v) => setState(() => _availability = v ?? _availability),
                ),
                const SizedBox(height: 12),
                TextField(controller: _experienceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Years of Experience', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 20),
                LoadingButton(
                  isLoading: _isSubmitting,
                  onPressed: () => _submit(user.uid),
                  label: existing == null ? 'Create Provider Profile' : 'Save Changes',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
