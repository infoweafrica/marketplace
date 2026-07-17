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
import '../providers/property_provider.dart';
import '../../domain/entities/property.dart';

const _kAmenityOptions = [
  'Parking', 'Security', 'Water Tank', 'Solar Power', 'Borehole',
  'Fenced Yard', 'Garden', 'Swimming Pool', 'Air Conditioning', 'Internet Ready',
];

class AddEditPropertyScreen extends ConsumerStatefulWidget {
  final Property? existingProperty;
  const AddEditPropertyScreen({super.key, this.existingProperty});
  @override
  ConsumerState<AddEditPropertyScreen> createState() => _AddEditPropertyScreenState();
}

class _AddEditPropertyScreenState extends ConsumerState<AddEditPropertyScreen> {
  final _titleCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _bedroomsCtrl = TextEditingController();
  final _bathroomsCtrl = TextEditingController();
  final _sizeCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _areaCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _propertyType = 'house';
  String _listingType = 'sale';
  bool _isNegotiable = true;
  bool _furnished = false;
  final Set<String> _amenities = {};
  bool _isSubmitting = false;
  String? _error;

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];
  static const int _maxImages = 6;

  bool get _isEditing => widget.existingProperty != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProperty;
    if (p != null) {
      _titleCtrl.text = p.title;
      _priceCtrl.text = p.price > 0 ? p.price.toStringAsFixed(0) : '';
      _bedroomsCtrl.text = p.bedrooms?.toString() ?? '';
      _bathroomsCtrl.text = p.bathrooms?.toString() ?? '';
      _sizeCtrl.text = p.sizeSqm?.toString() ?? '';
      _locationCtrl.text = p.location;
      _areaCtrl.text = p.area;
      _descCtrl.text = p.description;
      _propertyType = p.propertyType.isNotEmpty ? p.propertyType : 'house';
      _listingType = p.listingType.isNotEmpty ? p.listingType : 'sale';
      _isNegotiable = p.isNegotiable;
      _furnished = p.furnished;
      _amenities.addAll(p.amenities);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _priceCtrl.dispose();
    _bedroomsCtrl.dispose();
    _bathroomsCtrl.dispose();
    _sizeCtrl.dispose();
    _locationCtrl.dispose();
    _areaCtrl.dispose();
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
        _priceCtrl.text.trim().isEmpty ||
        _locationCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in title, price, and location.');
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) {
      setState(() => _error = 'You must be signed in to list a property.');
      return;
    }

    if (!(user.isVerified || user.businessVerified)) {
      setState(() => _error = 'Your account must be verified before you can list a property.');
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
        'agent_id': user.uid,
        'agent_name': user.businessName ?? user.displayName ?? '',
        'agent_phone': user.phoneNumber,
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'property_type': _propertyType,
        'listing_type': _listingType,
        'price': double.tryParse(_priceCtrl.text.trim()) ?? 0,
        'is_negotiable': _isNegotiable,
        'bedrooms': int.tryParse(_bedroomsCtrl.text.trim()),
        'bathrooms': int.tryParse(_bathroomsCtrl.text.trim()),
        'size_sqm': double.tryParse(_sizeCtrl.text.trim()),
        'furnished': _furnished,
        'amenities': _amenities.toList(),
        'location': _locationCtrl.text.trim(),
        'area': _areaCtrl.text.trim(),
      };
      // Editing doesn't reload existing remote image URLs into the picker,
      // so only touch image_urls when new photos were actually picked —
      // otherwise saving an edit would wipe the listing's existing photos.
      if (!_isEditing || imageUrls.isNotEmpty) {
        data['image_urls'] = imageUrls;
      }

      if (_isEditing) {
        await ref.read(propertyRepositoryProvider).updatePropertyListing(widget.existingProperty!.id, data);
      } else {
        await ref.read(propertyRepositoryProvider).createPropertyListing(data);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_isEditing ? 'Listing updated!' : 'Property submitted for review!'),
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
        Text('Property Photos (up to $_maxImages)', style: theme.textTheme.labelLarge),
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
      appBar: AppBar(title: const Text('List a Property', style: TextStyle(fontWeight: FontWeight.w700))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_user_outlined, size: 72, color: Colors.grey),
            const SizedBox(height: 16),
            Text('Verify your account to list a property', style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'To keep WeAfrica scam-free, only verified agents can list properties. '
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
      appBar: AppBar(title: Text(_isEditing ? 'Edit Property' : 'List a Property', style: const TextStyle(fontWeight: FontWeight.w700))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(controller: _titleCtrl, decoration: InputDecoration(labelText: 'Listing Title *', hintText: 'e.g. 3-Bedroom House in Area 47', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(initialValue: _propertyType, isExpanded: true, decoration: InputDecoration(labelText: 'Property Type', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: const [
                  DropdownMenuItem(value: 'house', child: Text('House')),
                  DropdownMenuItem(value: 'apartment', child: Text('Apartment')),
                  DropdownMenuItem(value: 'land', child: Text('Land')),
                  DropdownMenuItem(value: 'commercial', child: Text('Commercial')),
                  DropdownMenuItem(value: 'room', child: Text('Room')),
                ], onChanged: (v) => setState(() => _propertyType = v ?? 'house')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(initialValue: _listingType, isExpanded: true, decoration: InputDecoration(labelText: 'Listing Type', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: const [
                  DropdownMenuItem(value: 'sale', child: Text('For Sale')),
                  DropdownMenuItem(value: 'rent', child: Text('For Rent')),
                ], onChanged: (v) => setState(() => _listingType = v ?? 'sale')),
              ),
            ]),
            const SizedBox(height: 12),
            TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Price *', hintText: 'e.g. 45000000', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
            SwitchListTile(
              value: _isNegotiable,
              onChanged: (v) => setState(() => _isNegotiable = v),
              contentPadding: EdgeInsets.zero,
              title: const Text('Price is negotiable'),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _bedroomsCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Bedrooms', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _bathroomsCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Bathrooms', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _sizeCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Size (sqm)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
            ]),
            SwitchListTile(
              value: _furnished,
              onChanged: (v) => setState(() => _furnished = v),
              contentPadding: EdgeInsets.zero,
              title: const Text('Furnished'),
            ),
            const SizedBox(height: 12),
            Text('Amenities', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kAmenityOptions.map((a) {
                final selected = _amenities.contains(a);
                return FilterChip(
                  label: Text(a),
                  selected: selected,
                  onSelected: (v) => setState(() => v ? _amenities.add(a) : _amenities.remove(a)),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: TextField(controller: _locationCtrl, decoration: InputDecoration(labelText: 'Location *', hintText: 'e.g. Lilongwe', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
              const SizedBox(width: 12),
              Expanded(child: TextField(controller: _areaCtrl, decoration: InputDecoration(labelText: 'Area', hintText: 'e.g. Area 47', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))))),
            ]),
            const SizedBox(height: 12),
            TextField(controller: _descCtrl, maxLines: 5, decoration: InputDecoration(labelText: 'Description', hintText: 'Describe the property...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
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
