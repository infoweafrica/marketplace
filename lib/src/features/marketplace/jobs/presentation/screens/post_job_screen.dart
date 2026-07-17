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
import '../providers/job_provider.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import '../../domain/entities/job.dart';

class PostJobScreen extends ConsumerStatefulWidget {
  final JobPost? existingJob;
  const PostJobScreen({super.key, this.existingJob});
  @override
  ConsumerState<PostJobScreen> createState() => _PostJobScreenState();
}

// Job posts may never ask an applicant for money, in any form. This is a
// non-negotiable anti-scam rule, so it's enforced here rather than left to
// moderation after the fact.
const _kMoneyRequestPhrases = [
  'pay a fee',
  'pay an application fee',
  'application fee',
  'registration fee',
  'processing fee',
  'training fee',
  'send money',
  'send us money',
  'deposit required',
  'refundable deposit',
  'security deposit',
  'must pay',
  'pay to apply',
  'pay before',
  'upfront payment',
  'pay upfront',
  'money to secure',
  'pay for training',
  'pay for uniform',
  'pay for materials',
];

class _PostJobScreenState extends ConsumerState<PostJobScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _salaryCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  String _jobType = 'full-time';
  bool _isSubmitting = false;
  bool _agreedToFairHiringPolicy = false;
  String? _error;

  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];
  static const int _maxImages = 3;

  bool get _isEditing => widget.existingJob != null;

  @override
  void initState() {
    super.initState();
    final job = widget.existingJob;
    if (job != null) {
      _titleCtrl.text = job.title;
      _descCtrl.text = job.description;
      _locationCtrl.text = job.location;
      _salaryCtrl.text = job.salary;
      _companyCtrl.text = job.companyName;
      _jobType = job.jobType;
      // An existing live posting already passed the anti-scam checklist once;
      // don't force the employer to re-tick it on every edit.
      _agreedToFairHiringPolicy = true;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _locationCtrl.dispose();
    _salaryCtrl.dispose();
    _companyCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final remaining = _maxImages - _selectedImages.length;
    if (remaining <= 0) return;
    final images = await _picker.pickMultiImage(imageQuality: 70, limit: remaining);
    if (images.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(images.take(remaining));
      });
    }
  }

  void _removeImage(int index) {
    setState(() => _selectedImages.removeAt(index));
  }

  Future<void> _submit() async {
    if (_titleCtrl.text.trim().isEmpty ||
        _locationCtrl.text.trim().isEmpty ||
        _descCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please fill in job title, location, and description.');
      return;
    }

    final user = ref.read(currentUserProvider);
    if (user == null) {
      setState(() => _error = 'You must be signed in to post a job.');
      return;
    }

    if (!(user.isVerified || user.businessVerified)) {
      setState(() => _error = 'Your business must be verified before you can post a job.');
      return;
    }

    if (!_agreedToFairHiringPolicy) {
      setState(() => _error = 'Please confirm this listing complies with WeAfrica\'s fair hiring policy.');
      return;
    }

    final combinedText = '${_titleCtrl.text} ${_descCtrl.text}'.toLowerCase();
    final flaggedPhrase = _kMoneyRequestPhrases.firstWhere(
      (phrase) => combinedText.contains(phrase),
      orElse: () => '',
    );
    if (flaggedPhrase.isNotEmpty) {
      setState(() => _error =
          'Job posts may never ask applicants for money. Please remove wording like "$flaggedPhrase" and try again.');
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
        final tempJobId = DateTime.now().millisecondsSinceEpoch.toString();
        for (int i = 0; i < _selectedImages.length; i++) {
          final url = await storage.uploadImage(
            _selectedImages[i],
            productId: tempJobId,
            index: i,
          );
          imageUrls.add(url);
        }
      }

      final data = <String, dynamic>{
        'employer_id': user.uid,
        'company_name': _companyCtrl.text.trim().isEmpty
            ? (user.businessName ?? user.displayName ?? '')
            : _companyCtrl.text.trim(),
        'title': _titleCtrl.text.trim(),
        'description': _descCtrl.text.trim(),
        'salary': _salaryCtrl.text.trim(),
        'location': _locationCtrl.text.trim(),
        'job_type': _jobType,
        'contact_email': user.email,
        'contact_phone': user.phoneNumber,
      };
      // Editing doesn't reload the existing remote image URLs into the
      // picker, so only touch image_urls when new photos were actually
      // picked — otherwise saving an edit would wipe the job's existing photos.
      if (!_isEditing || imageUrls.isNotEmpty) {
        data['image_urls'] = imageUrls;
      }

      if (_isEditing) {
        await ref.read(jobRepositoryProvider).updateJobPost(widget.existingJob!.id, data);
      } else {
        await ref.read(jobRepositoryProvider).createJobPost(data);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_isEditing ? 'Job updated!' : 'Job posted successfully!'), backgroundColor: Colors.green),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      String msg;
      if (e is ServerException) {
        msg = e.message;
      } else {
        msg = userFacingMessage(e);
      }
      setState(() => _error = msg);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _buildImagePicker(ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Job Photos (optional, up to $_maxImages)', style: theme.textTheme.labelLarge),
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
      appBar: AppBar(title: const Text('Post a Job', style: TextStyle(fontWeight: FontWeight.w700))),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified_user_outlined, size: 72, color: Colors.grey),
            const SizedBox(height: 16),
            Text('Verify your business to post a job', style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'To keep WeAfrica Jobs scam-free, only verified businesses can post vacancies. '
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
      appBar: AppBar(title: Text(_isEditing ? 'Edit Job' : 'Post a Job', style: const TextStyle(fontWeight: FontWeight.w700))),
      body: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(controller: _titleCtrl, decoration: InputDecoration(labelText: 'Job Title *', hintText: 'e.g. Delivery Driver', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 12),
        TextField(controller: _companyCtrl, decoration: InputDecoration(labelText: 'Company Name', hintText: 'e.g. Swift Logistics Ltd', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 12),
        TextField(controller: _locationCtrl, decoration: InputDecoration(labelText: 'Location *', hintText: 'e.g. Lilongwe', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(initialValue: _jobType, isExpanded: true, decoration: InputDecoration(labelText: 'Job Type', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))), items: const [
          DropdownMenuItem(value: 'full-time', child: Text('Full-time')),
          DropdownMenuItem(value: 'part-time', child: Text('Part-time')),
          DropdownMenuItem(value: 'contract', child: Text('Contract')),
          DropdownMenuItem(value: 'freelance', child: Text('Freelance')),
        ], onChanged: (v) => setState(() => _jobType = v ?? 'full-time')),
        const SizedBox(height: 12),
        TextField(controller: _salaryCtrl, decoration: InputDecoration(labelText: 'Salary', hintText: 'e.g. MWK 150,000/month', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 12),
        TextField(controller: _descCtrl, maxLines: 5, decoration: InputDecoration(labelText: 'Description *', hintText: 'Describe the job requirements and responsibilities...', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
        const SizedBox(height: 16),
        _buildImagePicker(theme),
        const SizedBox(height: 16),
        CheckboxListTile(
          value: _agreedToFairHiringPolicy,
          onChanged: (v) => setState(() => _agreedToFairHiringPolicy = v ?? false),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            "I confirm this listing complies with WeAfrica's fair hiring policy "
            '(no discriminatory requirements, and this job will never ask applicants for money).',
            style: TextStyle(fontSize: 13),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: Colors.red)),
        ],
        const SizedBox(height: 24),
        LoadingButton(
          isLoading: _isSubmitting,
          onPressed: _submit,
          label: _isEditing ? 'Save Changes' : 'Post Job',
          style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        ),
      ])),
    );
  }
}
