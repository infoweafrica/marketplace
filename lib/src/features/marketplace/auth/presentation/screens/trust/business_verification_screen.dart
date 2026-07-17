import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../../../core/network/supabase_database_datasource.dart';
import '../../../../../../core/storage/supabase_storage_datasource.dart';
import '../../providers/auth_provider.dart';

class BusinessVerificationScreen extends ConsumerStatefulWidget {
  const BusinessVerificationScreen({super.key});

  @override
  ConsumerState<BusinessVerificationScreen> createState() =>
      _BusinessVerificationScreenState();
}

class _BusinessVerificationScreenState
    extends ConsumerState<BusinessVerificationScreen> {
  final _businessNameController = TextEditingController();
  final _locationController = TextEditingController();
  final _registrationNumberController = TextEditingController();
  final _picker = ImagePicker();

  XFile? _documentPhoto;
  Uint8List? _documentPhotoBytes;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _businessNameController.dispose();
    _locationController.dispose();
    _registrationNumberController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    final image = await _picker.pickImage(
      source: ImageSource.gallery,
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

  Future<void> _submitBusinessVerification() async {
    final businessName = _businessNameController.text.trim();
    final location = _locationController.text.trim();

    if (businessName.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter your business name')));
      return;
    }

    if (location.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your business location')),
      );
      return;
    }

    final registrationNumber = _registrationNumberController.text.trim();
    if (registrationNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter your business registration number'),
        ),
      );
      return;
    }

    if (_documentPhoto == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload your business document')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser;

      if (user == null) {
        throw Exception('You must be logged in');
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
        productId: 'business_${user.uid}',
      );

      await database.insert('identity_verifications', {
        'user_id': user.uid,
        'verification_type': 'business',
        'government_id_type': 'business_document',
        'business_name': businessName,
        'business_location': location,
        'business_registration_number': registrationNumber,
        'business_document_url': documentUrl,
        'verification_status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      });

      if (!mounted) return;

      // Refresh user data so profile completion updates
      try {
        await ref.read(authRepositoryProvider).refreshUser();
      } catch (_) {}

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Business verification submitted successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Business verification submitted'),
          content: const Text(
            'Your business documents were submitted for admin review.',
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

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Business verification failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSubmit =
        !_isSubmitting &&
        _businessNameController.text.trim().isNotEmpty &&
        _locationController.text.trim().isNotEmpty &&
        _registrationNumberController.text.trim().isNotEmpty &&
        _documentPhoto != null;

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('Business Verification'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Icon(Icons.business_center, size: 72, color: Colors.orange),
          const SizedBox(height: 16),
          const Text(
            'Verify your business',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Business verification helps customers trust your shop, service, or company.',
          ),
          const SizedBox(height: 24),

          TextField(
            controller: _businessNameController,
            decoration: const InputDecoration(
              labelText: 'Business name',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _locationController,
            decoration: const InputDecoration(
              labelText: 'Business location',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),

          TextField(
            controller: _registrationNumberController,
            decoration: const InputDecoration(
              labelText: 'Business registration number',
              hintText: 'As shown on your registration certificate',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),

          Card(
            child: ListTile(
              onTap: _isSubmitting ? null : _pickDocument,
              leading: const Icon(Icons.description),
              title: const Text('Business document'),
              subtitle: Text(
                _documentPhoto == null
                    ? 'Upload registration or proof of business'
                    : 'Document added',
              ),
              trailing: Icon(
                _documentPhoto == null
                    ? Icons.chevron_right
                    : Icons.check_circle,
                color: _documentPhoto == null ? null : Colors.green,
              ),
            ),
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

          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: canSubmit ? _submitBusinessVerification : null,
            icon: _isSubmitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.verified),
            label: Text(
              _isSubmitting ? 'Submitting...' : 'Submit Business Verification',
            ),
          ),
        ],
      ),
    );
  }
}
