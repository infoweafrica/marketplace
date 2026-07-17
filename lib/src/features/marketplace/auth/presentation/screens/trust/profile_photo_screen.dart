import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:weafrica_marketplace/src/core/constants/secrets.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_storage_datasource.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';

final imagePickerProvider = Provider<ImagePicker>((ref) => ImagePicker());

final supabaseStorageProvider = Provider<SupabaseStorageDataSource>((ref) {
  return SupabaseStorageDataSource(
    dio: Dio(BaseOptions(
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    )),
    supabaseUrl: Secrets.supabaseUrl,
    anonKey: Secrets.supabaseAnonKey,
  );
});

final profilePhotoUploadProvider =
    FutureProvider.autoDispose.family<String?, Uint8List>((ref, bytes) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) throw Exception('Not authenticated');

  final storage = ref.read(supabaseStorageProvider);
  final path = 'profile_photos/${user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg';

  final publicUrl = await storage.uploadBytes(
    bucket: 'avatars',
    path: path,
    bytes: bytes,
    contentType: 'image/jpeg',
    upsert: true,
  );

  return publicUrl;
});

class ProfilePhotoScreen extends ConsumerStatefulWidget {
  const ProfilePhotoScreen({super.key});

  @override
  ConsumerState<ProfilePhotoScreen> createState() =>
      _ProfilePhotoScreenState();
}

class _ProfilePhotoScreenState extends ConsumerState<ProfilePhotoScreen> {
  Uint8List? _imageBytes;
  bool _isUploading = false;
  String? _errorMessage;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ref.read(imagePickerProvider);
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to pick image: ${userFacingMessage(e)}';
      });
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () {
                Navigator.pop(ctx);
                _pickImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _uploadAndSave() async {
    if (_imageBytes == null) return;

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });

    try {
      // 1. Upload to Supabase Storage
      final uploadResult =
          await ref.read(profilePhotoUploadProvider(_imageBytes!).future);

      if (uploadResult == null) {
        throw Exception('Failed to get download URL after upload');
      }

      // 2. Update Firebase Auth user profile (so photoURL stays in sync)
      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser != null) {
        await firebaseUser.updatePhotoURL(uploadResult);
      }

      // 3. Update Supabase users table via repository
      final repo = ref.read(authRepositoryProvider);
      await repo.updateProfile(photoUrl: uploadResult);

      // 4. Refresh user data so UI picks up the change
      await repo.refreshUser();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo updated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop();
      }
    } catch (e) {
      setState(() {
        debugPrint("PROFILE_UPLOAD_ERROR: $e");
      _errorMessage = userFacingMessage(e);
        _isUploading = false;
      });
    }
  }

  void _removePhoto() async {
    try {
      setState(() {
        _isUploading = true;
        _errorMessage = null;
      });

      final firebaseUser = FirebaseAuth.instance.currentUser;
      if (firebaseUser != null) {
        await firebaseUser.updatePhotoURL(null);
      }

      final repo = ref.read(authRepositoryProvider);
      await repo.updateProfile(photoUrl: '');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo removed.'),
            backgroundColor: Colors.orange,
          ),
        );
        context.pop();
      }
    } catch (e) {
      setState(() {
        debugPrint("PROFILE_UPLOAD_ERROR: $e");
      _errorMessage = userFacingMessage(e);
        _isUploading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).valueOrNull;

    // Determine preview image provider
    ImageProvider? previewImage;
    if (_imageBytes != null) {
      previewImage = MemoryImage(_imageBytes!);
    } else if (user?.photoUrl != null && user!.photoUrl!.isNotEmpty) {
      previewImage = NetworkImage(user.photoUrl!);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile Photo'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 24),
            // Current or selected photo preview
            GestureDetector(
              onTap: _isUploading ? null : _showImageSourceDialog,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircleAvatar(
                    radius: 80,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    backgroundImage: previewImage,
                    child: previewImage == null
                        ? Icon(
                            Icons.person,
                            size: 80,
                            color: theme.colorScheme.primary,
                          )
                        : null,
                  ),
                  if (!_isUploading)
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: theme.colorScheme.primary,
                        child: const Icon(
                          Icons.camera_alt,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Tap the photo to change it',
              style: theme.textTheme.bodySmall?.copyWith(
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 32),

            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade700),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: TextStyle(
                          color: Colors.red.shade700,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Upload / Save button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed:
                    (_imageBytes != null && !_isUploading)
                        ? _uploadAndSave
                        : null,
                icon: _isUploading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.cloud_upload),
                label: Text(_isUploading ? 'Uploading...' : 'Save Photo'),
              ),
            ),
            const SizedBox(height: 12),

            // Remove photo option
            if (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _isUploading ? null : _removePhoto,
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  label: const Text(
                    'Remove Photo',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ),

            const SizedBox(height: 24),
            // Guidelines
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest
                    .withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Photo Guidelines',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _guidelineItem('Use a clear photo of your face'),
                  _guidelineItem('Well-lit, front-facing photos work best'),
                  _guidelineItem('No group photos or inappropriate content'),
                  _guidelineItem(
                    'A profile photo builds trust with other users',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _guidelineItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(color: Colors.grey)),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }
}