import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:weafrica_marketplace/src/core/constants/app_constants.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:weafrica_marketplace/src/core/storage/supabase_storage_datasource.dart';
import 'package:weafrica_marketplace/src/core/utils/image_compressor.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:weafrica_marketplace/src/theme.dart';

class QuickSellScreen extends ConsumerStatefulWidget {
  const QuickSellScreen({super.key});
  @override ConsumerState<QuickSellScreen> createState() => _QuickSellScreenState();
}

class _QuickSellScreenState extends ConsumerState<QuickSellScreen> {
  final _titleCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  String _category = 'electronics';
  bool _isUrgent = false;
  List<XFile> _selectedImages = [];
  bool _isSubmitting = false;

  @override
  void dispose() { _titleCtrl.dispose(); _priceCtrl.dispose(); super.dispose(); }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final images = await picker.pickMultiImage(imageQuality: 70, limit: 5);
    if (images.isNotEmpty) {
      setState(() => _selectedImages = images);
    }
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.isEmpty || _priceCtrl.text.isEmpty || _selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Please add a photo, title, and price'),
        backgroundColor: Colors.orange,
      ));
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(currentUserProvider);
      final db = SupabaseDatabaseDataSource(dio: Dio());
      final storage = SupabaseStorageDataSource(dio: Dio());

      // Compress and upload images
      final compressed = await ImageCompressor.compressMultiple(_selectedImages);
      final tempId = DateTime.now().millisecondsSinceEpoch.toString();
      final imageUrls = <String>[];

      for (int i = 0; i < compressed.length; i++) {
        final url = await storage.uploadImage(compressed[i], productId: tempId, index: i);
        imageUrls.add(url);
      }

      final price = double.tryParse(_priceCtrl.text.trim()) ?? 0;

      await db.insert('products', {
        'name': _titleCtrl.text.trim(),
        'description': 'Posted via Quick Sell',
        'price': price,
        'currency': 'MWK',
        'image_urls': imageUrls,
        'category_id': _category,
        'category_name': AppConstants.productCategories
            .firstWhere((e) => e.key == _category, orElse: () => MapEntry(_category, _category))
            .value,
        'seller_id': user?.uid ?? '',
        'seller_name': user?.displayName ?? 'Seller',
        'stock_quantity': 1,
        'is_available': true,
        'moderation_status': 'pending',
        'review_count': 0,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Listing posted! Pending admin approval.'),
          backgroundColor: Colors.green,
        ));
        context.go('/');
      }
    } catch (e) {
      if (mounted) {
        final errorMsg = e is ServerException ? e.message : 'Failed to post: $e';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(errorMsg),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(title: const Text('Quick Sell', style: TextStyle(fontWeight: FontWeight.w700)), leading: BackButton(onPressed: () => context.pop())),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(gradient: WeAfricaTheme.goldGradient, borderRadius: BorderRadius.circular(16)), child: const Column(children: [
          Icon(Icons.bolt_rounded, color: Color(0xFF0F172A), size: 40),
          SizedBox(height: 8),
          Text('Sell in 30 seconds', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0F172A))),
          SizedBox(height: 4),
          Text('Just add photo, title & price', style: TextStyle(fontSize: 13, color: Color(0xFF555555))),
        ])),
        const SizedBox(height: 20),

        // Photo picker
        if (_selectedImages.isEmpty)
          _buildPhotoPicker()
        else
          _buildPhotoGrid(),

        const SizedBox(height: 16),
        TextField(controller: _titleCtrl, decoration: InputDecoration(labelText: 'Product Title *', hintText: 'e.g. iPhone 13 Pro Max', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 12),
        TextField(controller: _priceCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Price (MWK) *', hintText: 'e.g. 250000', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _category,
          decoration: InputDecoration(labelText: 'Category', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
          isExpanded: true,
          items: AppConstants.productCategories
              .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis)))
              .toList(),
          onChanged: (v) => setState(() => _category = v ?? 'electronics'),
        ),
        const SizedBox(height: 12),
        SwitchListTile(value: _isUrgent, onChanged: (v) => setState(() => _isUrgent = v), title: const Text('Mark as urgent sale', style: TextStyle(fontWeight: FontWeight.w600)), subtitle: const Text('Urgent listings get 3x visibility'), secondary: const Icon(Icons.timer, color: WeAfricaTheme.accent)),
        const SizedBox(height: 20),
        SizedBox(
          height: 52,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _submit,
            style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
            child: _isSubmitting
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0F172A)))
                : const Text('Post Listing Now', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
        ),
      ])),
    );
  }

  Widget _buildPhotoPicker() {
    return InkWell(
      onTap: _pickImages,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        height: 180,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.camera_alt_rounded, size: 48, color: WeAfricaTheme.accent),
              SizedBox(height: 8),
              Text('Tap to add photo', style: TextStyle(fontWeight: FontWeight.w600, color: WeAfricaTheme.accent)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoGrid() {
    return SizedBox(
      height: 180,
      child: Row(
        children: [
          // Photo preview
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _selectedImages.length + 1,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                if (index == _selectedImages.length) {
                  return InkWell(
                    onTap: _pickImages,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 140,
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE5E5E5), width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.add, color: WeAfricaTheme.accent, size: 36),
                    ),
                  );
                }
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(_selectedImages[index].path),
                        width: 140,
                        height: 180,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 140, height: 180,
                          color: Colors.grey.shade200,
                          child: const Icon(Icons.image, color: Colors.grey),
                        ),
                      ),
                    ),
                    Positioned(
                      top: -4, right: -4,
                      child: GestureDetector(
                        onTap: () => setState(() { _selectedImages.removeAt(index); }),
                        child: Container(
                          width: 24, height: 24,
                          decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(blurRadius: 4, color: Colors.black26)]),
                          child: Icon(Icons.close, size: 14, color: Colors.red.shade400),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}