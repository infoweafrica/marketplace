import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:weafrica_marketplace/src/core/constants/app_constants.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_storage_datasource.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/shared_widgets/loading_button.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../providers/business_provider.dart';

class EditBusinessProfileScreen extends ConsumerStatefulWidget {
  const EditBusinessProfileScreen({super.key});
  @override
  ConsumerState<EditBusinessProfileScreen> createState() => _EditBusinessProfileScreenState();
}

class _EditBusinessProfileScreenState extends ConsumerState<EditBusinessProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _hoursCtrl = TextEditingController();
  final _whatsappCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  String? _category;
  String? _bannerUrl;
  List<String> _photos = [];
  bool _isSaving = false;
  bool _isUploadingBanner = false;
  bool _isUploadingPhoto = false;
  String? _error;
  bool _loaded = false;

  @override
  void dispose() {
    _nameCtrl.dispose(); _descCtrl.dispose(); _addressCtrl.dispose();
    _hoursCtrl.dispose(); _whatsappCtrl.dispose(); _websiteCtrl.dispose();
    super.dispose();
  }

  void _prefill(Map<String, dynamic>? profile) {
    if (_loaded || profile == null) return;
    _loaded = true;
    _nameCtrl.text = profile['business_name'] as String? ?? '';
    _descCtrl.text = profile['business_description'] as String? ?? '';
    _addressCtrl.text = profile['business_address'] as String? ?? '';
    _hoursCtrl.text = profile['business_hours'] as String? ?? '';
    _whatsappCtrl.text = profile['business_whatsapp'] as String? ?? '';
    _websiteCtrl.text = profile['business_website'] as String? ?? '';
    _category = profile['business_category'] as String?;
    _bannerUrl = profile['store_banner_url'] as String?;
    _photos = (profile['business_photos'] as List?)?.cast<String>() ?? [];
  }

  Future<void> _pickBanner() async {
    final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image == null) return;
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    setState(() => _isUploadingBanner = true);
    try {
      final bytes = await image.readAsBytes();
      final url = await SupabaseStorageDataSource(dio: Dio()).uploadBytes(
        bucket: 'avatars',
        path: 'business/$uid/banner_${DateTime.now().millisecondsSinceEpoch}.jpg',
        bytes: bytes,
        upsert: true,
      );
      setState(() => _bannerUrl = url);
    } catch (e) {
      setState(() => _error = 'Failed to upload banner: $e');
    } finally {
      setState(() => _isUploadingBanner = false);
    }
  }

  Future<void> _pickPhoto() async {
    if (_photos.length >= 8) {
      setState(() => _error = 'You can add up to 8 photos.');
      return;
    }
    final image = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 75);
    if (image == null) return;
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    setState(() => _isUploadingPhoto = true);
    try {
      final Uint8List bytes = await image.readAsBytes();
      final url = await SupabaseStorageDataSource(dio: Dio()).uploadBytes(
        bucket: 'avatars',
        path: 'business/$uid/photo_${DateTime.now().millisecondsSinceEpoch}.jpg',
        bytes: bytes,
        upsert: true,
      );
      setState(() => _photos = [..._photos, url]);
    } catch (e) {
      setState(() => _error = 'Failed to upload photo: $e');
    } finally {
      setState(() => _isUploadingPhoto = false);
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty || _addressCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in your business name and address.');
      return;
    }
    final uid = ref.read(currentUserProvider)?.uid;
    if (uid == null) return;
    setState(() { _isSaving = true; _error = null; });
    try {
      await ref.read(businessRepositoryProvider).updateBusinessProfile(
        userId: uid,
        businessName: _nameCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        category: _category,
        address: _addressCtrl.text.trim(),
        hours: _hoursCtrl.text.trim(),
        whatsapp: _whatsappCtrl.text.trim().isEmpty ? null : _whatsappCtrl.text.trim(),
        website: _websiteCtrl.text.trim().isEmpty ? null : _websiteCtrl.text.trim(),
        bannerUrl: _bannerUrl,
        photos: _photos,
      );
      ref.invalidate(businessProfileProvider(uid));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Business profile saved!'), backgroundColor: Colors.green),
      );
      context.pop();
    } catch (e) {
      setState(() => _error = 'Failed to save: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(currentUserProvider)?.uid;
    final profileAsync = uid == null ? null : ref.watch(businessProfileProvider(uid));

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(title: const Text('Business Profile', style: TextStyle(fontWeight: FontWeight.w700))),
      body: profileAsync == null
          ? const Center(child: Text('Please sign in.'))
          : profileAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (data) {
                _prefill(data == null ? null : {
                  'business_name': data.businessName,
                  'business_description': data.description,
                  'business_address': data.address,
                  'business_hours': data.hours,
                  'business_whatsapp': data.whatsapp,
                  'business_website': data.website,
                  'business_category': data.category,
                  'store_banner_url': data.bannerUrl,
                  'business_photos': data.photos,
                });
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    GestureDetector(
                      onTap: _isUploadingBanner ? null : _pickBanner,
                      child: Container(
                        height: 140,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          color: Colors.grey[200],
                          image: _bannerUrl != null ? DecorationImage(image: NetworkImage(_bannerUrl!), fit: BoxFit.cover) : null,
                        ),
                        child: _isUploadingBanner
                            ? const Center(child: CircularProgressIndicator())
                            : (_bannerUrl == null
                                ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                                    Icon(Icons.add_photo_alternate_outlined, size: 32, color: Colors.grey),
                                    SizedBox(height: 6),
                                    Text('Add cover photo', style: TextStyle(color: Colors.grey)),
                                  ]))
                                : null),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: 'Business Name *', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _category,
                      decoration: InputDecoration(labelText: 'Category', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                      isExpanded: true,
                      items: AppConstants.productCategories.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (v) => setState(() => _category = v),
                    ),
                    const SizedBox(height: 12),
                    TextField(controller: _descCtrl, maxLines: 4, decoration: InputDecoration(labelText: 'Description', hintText: 'Tell customers what your business offers...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                    const SizedBox(height: 12),
                    TextField(controller: _addressCtrl, decoration: InputDecoration(labelText: 'Address *', hintText: 'e.g. Area 3, Lilongwe', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                    const SizedBox(height: 12),
                    TextField(controller: _hoursCtrl, decoration: InputDecoration(labelText: 'Opening Hours', hintText: 'e.g. Mon-Sat 8am-6pm', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                    const SizedBox(height: 12),
                    TextField(controller: _whatsappCtrl, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: 'WhatsApp Number', hintText: 'e.g. 0991234567', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                    const SizedBox(height: 12),
                    TextField(controller: _websiteCtrl, keyboardType: TextInputType.url, decoration: InputDecoration(labelText: 'Website', hintText: 'https://...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
                    const SizedBox(height: 16),
                    const Text('Photos', style: TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 90,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          ..._photos.map((url) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Stack(children: [
                                  ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.network(url, width: 90, height: 90, fit: BoxFit.cover)),
                                  Positioned(
                                    top: 2, right: 2,
                                    child: GestureDetector(
                                      onTap: () => setState(() => _photos = _photos.where((p) => p != url).toList()),
                                      child: const CircleAvatar(radius: 11, backgroundColor: Colors.black54, child: Icon(Icons.close, size: 14, color: Colors.white)),
                                    ),
                                  ),
                                ]),
                              )),
                          GestureDetector(
                            onTap: _isUploadingPhoto ? null : _pickPhoto,
                            child: Container(
                              width: 90, height: 90,
                              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey[400]!)),
                              child: _isUploadingPhoto ? const Center(child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_a_photo_outlined, color: Colors.grey),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                    ],
                    const SizedBox(height: 24),
                    LoadingButton(
                      isLoading: _isSaving,
                      onPressed: _save,
                      label: 'Save Business Profile',
                      style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    ),
                  ]),
                );
              },
            ),
    );
  }
}
