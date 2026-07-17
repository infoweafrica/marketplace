import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/shared_widgets/loading_button.dart';
import '../../data/service_repository.dart';
import '../../domain/entities/service_entities.dart';
import '../providers/service_provider.dart';

class AddServiceListingScreen extends ConsumerStatefulWidget {
  final ServiceListing? existingListing;
  const AddServiceListingScreen({super.key, this.existingListing});

  @override
  ConsumerState<AddServiceListingScreen> createState() => _AddServiceListingScreenState();
}

class _AddServiceListingScreenState extends ConsumerState<AddServiceListingScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  String _priceType = 'fixed';
  bool _isSubmitting = false;
  String? _error;

  bool get _isEditing => widget.existingListing != null;

  @override
  void initState() {
    super.initState();
    final listing = widget.existingListing;
    if (listing != null) {
      _titleCtrl.text = listing.title;
      _descCtrl.text = listing.description;
      _priceCtrl.text = listing.price > 0 ? listing.price.toStringAsFixed(0) : '';
      _locationCtrl.text = listing.location;
      _priceType = listing.priceType;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _locationCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(ServiceProfile profile) async {
    if (_titleCtrl.text.trim().isEmpty || _priceCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in the title and price.');
      return;
    }
    final price = double.tryParse(_priceCtrl.text.trim());
    if (price == null || price <= 0) {
      setState(() => _error = 'Please enter a valid price.');
      return;
    }
    setState(() {
      _isSubmitting = true;
      _error = null;
    });
    try {
      final data = {
        'provider_id': profile.userId,
        'profile_id': profile.id,
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'price': price,
        'price_type': _priceType,
        'currency': profile.currency,
        'category': profile.serviceType,
        'location': _locationCtrl.text.trim().isEmpty ? profile.location : _locationCtrl.text.trim(),
      };

      if (_isEditing) {
        await ref.read(serviceRepositoryProvider).updateListing(widget.existingListing!.id, data);
      } else {
        await ref.read(serviceRepositoryProvider).createListing(data);
      }
      ref.invalidate(myServiceListingsProvider(profile.userId));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing
              ? 'Listing updated!'
              : 'Listing submitted for review — it will go live once approved.'),
          backgroundColor: Colors.green,
        ),
      );
      context.pop();
    } catch (e) {
      setState(() => _error = 'Failed to save listing: $e');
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
      appBar: AppBar(title: Text(_isEditing ? 'Edit Service Listing' : 'Add Service Listing')),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (profile) {
          if (profile == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('You need a service provider profile before you can add a listing.', textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.push('/services/become-provider'),
                      child: const Text('Set Up Provider Profile'),
                    ),
                  ],
                ),
              ),
            );
          }
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Category: ${ServiceTypes.labelFor(profile.serviceType)}', style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                TextField(controller: _titleCtrl, decoration: InputDecoration(labelText: 'Listing Title *', hintText: 'e.g. Emergency pipe repair', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 12),
                TextField(controller: _descCtrl, maxLines: 4, decoration: InputDecoration(labelText: 'Description', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    flex: 2,
                    child: TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Price *', prefixText: '${profile.currency} ', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                    isExpanded: true,
                      initialValue: _priceType,
                      decoration: InputDecoration(labelText: 'Type', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                      items: const [
                        DropdownMenuItem(value: 'fixed', child: Text('Fixed')),
                        DropdownMenuItem(value: 'hourly', child: Text('Hourly')),
                        DropdownMenuItem(value: 'daily', child: Text('Daily')),
                        DropdownMenuItem(value: 'negotiable', child: Text('Negotiable')),
                      ],
                      onChanged: (v) => setState(() => _priceType = v ?? _priceType),
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                TextField(controller: _locationCtrl, decoration: InputDecoration(labelText: 'Location (optional override)', hintText: profile.location, border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 20),
                LoadingButton(isLoading: _isSubmitting, onPressed: () => _submit(profile), label: _isEditing ? 'Save Changes' : 'Submit Listing'),
              ],
            ),
          );
        },
      ),
    );
  }
}
