import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:weafrica_marketplace/src/core/storage/supabase_storage_datasource.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/shared_widgets/loading_button.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import '../providers/vehicle_provider.dart';
import '../../domain/entities/vehicle.dart';

class AddEditVehicleScreen extends ConsumerStatefulWidget {
  final Vehicle? existingVehicle;
  const AddEditVehicleScreen({super.key, this.existingVehicle});
  @override
  ConsumerState<AddEditVehicleScreen> createState() => _AddEditVehicleScreenState();
}

class _AddEditVehicleScreenState extends ConsumerState<AddEditVehicleScreen> {
  final _titleCtrl = TextEditingController();
  final _makeCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _yearCtrl = TextEditingController();
  final _mileageCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _registrationCtrl = TextEditingController();
  final _vinCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _condition = 'used';
  String _transmission = 'manual';
  String _fuelType = 'petrol';
  String _bodyType = 'sedan';
  String _ownershipType = 'first_owner';
  bool _isNegotiable = true;
  bool _isSubmitting = false;
  String? _error;

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];
  static const int _maxImages = 6;

  bool get _isEditing => widget.existingVehicle != null;

  @override
  void initState() {
    super.initState();
    final v = widget.existingVehicle;
    if (v != null) {
      _titleCtrl.text = v.title;
      _makeCtrl.text = v.make;
      _modelCtrl.text = v.model;
      _yearCtrl.text = v.year > 0 ? v.year.toString() : '';
      _mileageCtrl.text = v.mileageKm > 0 ? v.mileageKm.toString() : '';
      _colorCtrl.text = v.color;
      _priceCtrl.text = v.price > 0 ? v.price.toStringAsFixed(0) : '';
      _registrationCtrl.text = v.registrationNumber;
      _vinCtrl.text = v.vinNumber;
      _descCtrl.text = v.description;
      _condition = v.condition.isNotEmpty ? v.condition : 'used';
      _transmission = v.transmission.isNotEmpty ? v.transmission : 'manual';
      _fuelType = v.fuelType.isNotEmpty ? v.fuelType : 'petrol';
      _bodyType = v.bodyType.isNotEmpty ? v.bodyType : 'sedan';
      _ownershipType = v.ownershipType.isNotEmpty ? v.ownershipType : 'first_owner';
      _isNegotiable = v.isNegotiable;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _makeCtrl.dispose();
    _modelCtrl.dispose();
    _yearCtrl.dispose();
    _mileageCtrl.dispose();
    _colorCtrl.dispose();
    _priceCtrl.dispose();
    _registrationCtrl.dispose();
    _vinCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final remaining = _maxImages - _selectedImages.length;
    if (remaining <= 0) return;
    final images = await _picker.pickMultiImage(imageQuality: 70, limit: remaining);
    if (images.isNotEmpty) {
      setState(() => _selectedImages.addAll(images.take(remaining)));
    }
  }

  void _removeImage(int index) {
    setState(() => _selectedImages.removeAt(index));
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty ||
        _makeCtrl.text.trim().isEmpty ||
        _modelCtrl.text.trim().isEmpty ||
        _priceCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in title, make, model, and price.');
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) {
      setState(() => _error = 'You must be signed in to list a vehicle.');
      return;
    }

    if (!(user.isVerified || user.businessVerified)) {
      setState(() => _error = 'Your account must be verified before you can list a vehicle.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final imageUrls = <String>[];
      if (_selectedImages.isNotEmpty) {
        final storage = SupabaseStorageDataSource(dio: Dio());
        final tempId = DateTime.now().millisecondsSinceEpoch.toString();
        for (int i = 0; i < _selectedImages.length; i++) {
          final url = await storage.uploadImage(_selectedImages[i], productId: tempId, index: i);
          imageUrls.add(url);
        }
      }

      final data = <String, dynamic>{
        'seller_id': user.uid,
        'seller_name': user.businessName ?? user.displayName ?? '',
        'seller_phone': user.phoneNumber,
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'make': _makeCtrl.text.trim(),
        'model': _modelCtrl.text.trim(),
        'year': int.tryParse(_yearCtrl.text.trim()) ?? 0,
        'mileage_km': int.tryParse(_mileageCtrl.text.trim()) ?? 0,
        'condition': _condition,
        'transmission': _transmission,
        'fuel_type': _fuelType,
        'body_type': _bodyType,
        'color': _colorCtrl.text.trim(),
        'price': double.tryParse(_priceCtrl.text.trim()) ?? 0,
        'is_negotiable': _isNegotiable,
        'registration_number': _registrationCtrl.text.trim(),
        'vin_number': _vinCtrl.text.trim(),
        'ownership_type': _ownershipType,
      };
      // Editing doesn't reload existing remote image URLs into the picker,
      // so only touch image_urls when new photos were actually picked —
      // otherwise saving an edit would wipe the listing's existing photos.
      if (!_isEditing || imageUrls.isNotEmpty) {
        data['image_urls'] = imageUrls;
      }

      if (_isEditing) {
        await ref.read(vehicleRepositoryProvider).updateVehicleListing(widget.existingVehicle!.id, data);
      } else {
        await ref.read(vehicleRepositoryProvider).createVehicleListing(data);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Listing updated!' : 'Vehicle submitted for review!'),
          backgroundColor: Colors.green,
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      final msg = e is ServerException ? e.message : userFacingMessage(e);
      setState(() => _error = msg);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildImagePicker(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Vehicle Photos (up to $_maxImages)', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        SizedBox(
          height: 100,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (int i = 0; i < _selectedImages.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: kIsWeb
                            ? Image.network(
                                _selectedImages[i].path,
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 100,
                                  height: 100,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.image),
                                ),
                              )
                            : Image.file(
                                File(_selectedImages[i].path),
                                width: 100,
                                height: 100,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                  width: 100,
                                  height: 100,
                                  color: Colors.grey.shade200,
                                  child: const Icon(Icons.image),
                                ),
                              ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => _removeImage(i),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                            child: const Icon(Icons.close, size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_selectedImages.length < _maxImages)
                InkWell(
                  onTap: _pickImages,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined, color: Colors.grey),
                        SizedBox(height: 4),
                        Text('Add', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVerificationGate(ThemeData theme) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(title: const Text('List a Vehicle', style: TextStyle(fontWeight: FontWeight.w700))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_user_outlined, size: 72, color: Colors.grey),
            const SizedBox(height: 16),
            Text('Verify your account to list a vehicle', style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'To keep WeAfrica scam-free, only verified sellers can list vehicles. '
              'Verify with a valid ID or business registration number to continue.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.push('/id-verification'),
              style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A)),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Text('Verify Now'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(currentUserProvider);
    if (user == null || !(user.isVerified || user.businessVerified)) {
      return _buildVerificationGate(theme);
    }
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(title: Text(_isEditing ? 'Edit Vehicle' : 'List a Vehicle', style: const TextStyle(fontWeight: FontWeight.w700))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: _titleCtrl, decoration: InputDecoration(labelText: 'Listing Title *', hintText: 'e.g. 2018 Toyota Hilux', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _makeCtrl, decoration: InputDecoration(labelText: 'Make *', hintText: 'Toyota', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _modelCtrl, decoration: InputDecoration(labelText: 'Model *', hintText: 'Hilux', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _yearCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Year', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _mileageCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Mileage (km)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: _condition, isExpanded: true, decoration: InputDecoration(labelText: 'Condition', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: const [
              DropdownMenuItem(value: 'new', child: Text('New')),
              DropdownMenuItem(value: 'used', child: Text('Used')),
            ], onChanged: (v) => setState(() => _condition = v ?? 'used')),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(initialValue: _transmission, isExpanded: true, decoration: InputDecoration(labelText: 'Transmission', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: const [
                  DropdownMenuItem(value: 'manual', child: Text('Manual')),
                  DropdownMenuItem(value: 'automatic', child: Text('Automatic')),
                ], onChanged: (v) => setState(() => _transmission = v ?? 'manual')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(initialValue: _fuelType, isExpanded: true, decoration: InputDecoration(labelText: 'Fuel Type', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: const [
                  DropdownMenuItem(value: 'petrol', child: Text('Petrol')),
                  DropdownMenuItem(value: 'diesel', child: Text('Diesel')),
                  DropdownMenuItem(value: 'hybrid', child: Text('Hybrid')),
                  DropdownMenuItem(value: 'electric', child: Text('Electric')),
                ], onChanged: (v) => setState(() => _fuelType = v ?? 'petrol')),
              ),
            ]),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: _bodyType, isExpanded: true, decoration: InputDecoration(labelText: 'Body Type', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: const [
              DropdownMenuItem(value: 'sedan', child: Text('Sedan')),
              DropdownMenuItem(value: 'suv', child: Text('SUV')),
              DropdownMenuItem(value: 'hatchback', child: Text('Hatchback')),
              DropdownMenuItem(value: 'pickup', child: Text('Pickup')),
              DropdownMenuItem(value: 'van', child: Text('Van')),
              DropdownMenuItem(value: 'motorcycle', child: Text('Motorcycle')),
              DropdownMenuItem(value: 'truck', child: Text('Truck')),
            ], onChanged: (v) => setState(() => _bodyType = v ?? 'sedan')),
            const SizedBox(height: 12),
            TextField(controller: _colorCtrl, decoration: InputDecoration(labelText: 'Color', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height: 12),
            TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Price *', hintText: 'e.g. 8500000', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            SwitchListTile(
              value: _isNegotiable,
              onChanged: (v) => setState(() => _isNegotiable = v),
              contentPadding: EdgeInsets.zero,
              title: const Text('Price is negotiable'),
            ),
            const SizedBox(height: 12),
            TextField(controller: _registrationCtrl, decoration: InputDecoration(labelText: 'Registration Number (optional)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height: 12),
            TextField(controller: _vinCtrl, decoration: InputDecoration(labelText: 'VIN Number (optional)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(initialValue: _ownershipType, isExpanded: true, decoration: InputDecoration(labelText: 'Ownership', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: const [
              DropdownMenuItem(value: 'first_owner', child: Text('First Owner')),
              DropdownMenuItem(value: 'second_owner', child: Text('Second Owner')),
              DropdownMenuItem(value: 'third_owner_or_more', child: Text('Third Owner or More')),
            ], onChanged: (v) => setState(() => _ownershipType = v ?? 'first_owner')),
            const SizedBox(height: 12),
            TextField(controller: _descCtrl, maxLines: 5, decoration: InputDecoration(labelText: 'Description', hintText: 'Describe the vehicle\'s condition and features...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height: 16),
            _buildImagePicker(theme),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: const TextStyle(color: Colors.red)),
            ],
            const SizedBox(height: 24),
            LoadingButton(
              isLoading: _isSubmitting,
              onPressed: _submit,
              label: _isEditing ? 'Save Changes' : 'Submit for Review',
              style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            ),
          ],
        ),
      ),
    );
  }
}
