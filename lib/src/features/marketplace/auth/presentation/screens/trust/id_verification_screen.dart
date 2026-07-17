import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../../../../core/network/supabase_database_datasource.dart';
import '../../../../../../core/storage/supabase_storage_datasource.dart';
import '../../providers/auth_provider.dart';

class IdVerificationScreen extends ConsumerStatefulWidget {
  const IdVerificationScreen({super.key});

  @override
  ConsumerState<IdVerificationScreen> createState() => _IdVerificationScreenState();
}

class _IdVerificationScreenState extends ConsumerState<IdVerificationScreen> {
  final ImagePicker _picker = ImagePicker();

  String? _selectedType;
  XFile? _documentPhoto;
  Uint8List? _documentPhotoBytes;
  XFile? _selfiePhoto;
  Uint8List? _selfiePhotoBytes;
  bool _isSubmitting = false;

  void _selectType(String type) {
    setState(() => _selectedType = type);
  }

  Future<void> _pickDocumentPhoto(ImageSource source) async {
    final image = await _picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1600,
    );

    if (image == null) return;

    final bytes = await image.readAsBytes();

    setState(() {
      _documentPhoto = image;
      _documentPhotoBytes = bytes;
    });
  }

  Future<void> _pickSelfie() async {
    final image = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      imageQuality: 80,
      maxWidth: 1200,
    );

    if (image == null) return;

    final bytes = await image.readAsBytes();

    setState(() {
      _selfiePhoto = image;
      _selfiePhotoBytes = bytes;
    });
  }

  void _showPhotoOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(context);
                _pickDocumentPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickDocumentPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _startVerification() async {
    if (_selectedType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose National ID or Passport first')),
      );
      return;
    }

    if (_documentPhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Take or upload your document photo first'),
        ),
      );
      return;
    }

    if (_selfiePhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Take a selfie so we can match it to your ID'),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('You must be logged in')));
        return;
      }

      final dio = Dio();
      final storage = SupabaseStorageDataSource(
        dio: dio,
        bucket: 'verification-documents',
        private: true,
      );
      final database = SupabaseDatabaseDataSource(dio: dio);

      final documentUrl = await storage.uploadImage(
        _documentPhoto!,
        productId: user.uid,
        index: 0,
      );
      final selfieUrl = await storage.uploadImage(
        _selfiePhoto!,
        productId: user.uid,
        index: 1,
      );

      await database.insert('identity_verifications', {
        'user_id': user.uid,
        'verification_type': 'identity',
        'government_id_type': _selectedType,
        'government_id_front_url': documentUrl,
        'selfie_photo_url': selfieUrl,
        'verification_status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });

      // Store the submitted document and mark it pending — do NOT set
      // id_verified here. That was the bug: it let anyone self-grant the
      // "ID Verified" trust badge just by uploading any photo, with zero
      // human review. The badge is only granted when an admin approves the
      // identity_verifications row above (see admin_verifications_screen.dart
      // + AdminRepositoryImpl.approveVerification).

      if (!mounted) return;

      // Refresh user data so profile completion updates
      try {
        await ref.read(authRepositoryProvider).refreshUser();
      } catch (_) {}

      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ID verification submitted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Verification submitted'),
          content: Text(
            'Your $_selectedType document and selfie were submitted for review.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Verification failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit =
        !_isSubmitting &&
        _selectedType != null &&
        _documentPhoto != null &&
        _selfiePhoto != null;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('ID Verification'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Icon(Icons.badge, size: 72, color: Colors.green),
          const SizedBox(height: 16),
          const Text(
            'Verify your identity',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Choose document type, upload a clear photo, then take a selfie so we can match your face to your ID.',
          ),
          const SizedBox(height: 24),

          _tile(
            Icons.credit_card,
            'National ID',
            'Use your national identity card',
            selected: _selectedType == 'National ID',
            onTap: () => _selectType('National ID'),
          ),
          _tile(
            Icons.flight,
            'Passport',
            'Use your passport document',
            selected: _selectedType == 'Passport',
            onTap: () => _selectType('Passport'),
          ),
          _tile(
            Icons.camera_alt,
            'Take or upload ID photo',
            _documentPhoto == null ? 'Required' : 'Photo added',
            selected: _documentPhoto != null,
            onTap: _showPhotoOptions,
          ),

          if (_documentPhoto != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: kIsWeb && _documentPhotoBytes != null
                  ? Image.memory(
                      _documentPhotoBytes!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : Image.file(
                      File(_documentPhoto!.path),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
            ),
          ],

          const SizedBox(height: 12),
          _tile(
            Icons.face_retouching_natural,
            'Take a selfie',
            _selfiePhoto == null ? 'Required' : 'Selfie added',
            selected: _selfiePhoto != null,
            onTap: _pickSelfie,
          ),

          if (_selfiePhoto != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: kIsWeb && _selfiePhotoBytes != null
                  ? Image.memory(
                      _selfiePhotoBytes!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    )
                  : Image.file(
                      File(_selfiePhoto!.path),
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
            ),
          ],

          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: canSubmit ? _startVerification : null,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file),
            label: Text(
              _isSubmitting
                  ? 'Submitting...'
                  : canSubmit
                      ? 'Submit Verification'
                      : 'Complete Required Steps',
            ),
          ),
        ],
      ),
    );
  }

  Widget _tile(
    IconData icon,
    String title,
    String subtitle, {
    required VoidCallback onTap,
    bool selected = false,
  }) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: Icon(icon, color: selected ? Colors.green : null),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: Icon(
          selected ? Icons.check_circle : Icons.chevron_right,
          color: selected ? Colors.green : null,
        ),
      ),
    );
  }
}
