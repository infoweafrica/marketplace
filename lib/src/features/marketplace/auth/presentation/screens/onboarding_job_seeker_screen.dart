import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/core/errors/exceptions.dart';
import 'package:weafrica_marketplace/src/shared_widgets/loading_button.dart';
import 'package:weafrica_marketplace/src/theme.dart';
import '../../../jobs/domain/entities/job_seeker_profile.dart';
import '../../../jobs/presentation/providers/job_seeker_profile_provider.dart';
import '../providers/auth_provider.dart';

class OnboardingJobSeekerScreen extends ConsumerStatefulWidget {
  const OnboardingJobSeekerScreen({super.key});

  @override
  ConsumerState<OnboardingJobSeekerScreen> createState() =>
      _OnboardingJobSeekerScreenState();
}

class _OnboardingJobSeekerScreenState
    extends ConsumerState<OnboardingJobSeekerScreen> {
  final _nameCtrl = TextEditingController();
  final _headlineCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _skillsCtrl = TextEditingController();
  final _yearsCtrl = TextEditingController();
  String _jobTypePreference = 'full-time';
  bool _isAvailable = true;

  bool _isSubmitting = false;
  bool _loadedExistingProfile = false;
  String? _existingProfileId;
  String? _error;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _headlineCtrl.dispose();
    _locationCtrl.dispose();
    _phoneCtrl.dispose();
    _skillsCtrl.dispose();
    _yearsCtrl.dispose();
    super.dispose();
  }

  void _prefillFromProfile(JobSeekerProfile profile) {
    _existingProfileId = profile.id;
    _nameCtrl.text = profile.displayName;
    _headlineCtrl.text = profile.headline;
    _locationCtrl.text = profile.location;
    _phoneCtrl.text = profile.phoneNumber;
    _skillsCtrl.text = profile.skills.join(', ');
    _yearsCtrl.text = profile.yearsExperience > 0 ? profile.yearsExperience.toString() : '';
    _jobTypePreference = profile.jobTypePreference;
    _isAvailable = profile.isAvailable;
  }

  Future<void> _submit() async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      setState(() => _error = 'You must be signed in to create a job seeker profile.');
      return;
    }
    if (_nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Please enter your name.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      final skills = _skillsCtrl.text
          .split(',')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();

      final data = {
        'user_id': user.uid,
        'display_name': _nameCtrl.text.trim(),
        'headline': _headlineCtrl.text.trim(),
        'location': _locationCtrl.text.trim(),
        'phone_number': _phoneCtrl.text.trim(),
        'email': user.email ?? '',
        'skills': skills,
        'years_experience': int.tryParse(_yearsCtrl.text.trim()) ?? 0,
        'job_type_preference': _jobTypePreference,
        'is_available': _isAvailable,
      };

      final repo = ref.read(jobSeekerProfileRepositoryProvider);
      if (_existingProfileId != null) {
        await repo.updateProfile(_existingProfileId!, data);
      } else {
        await repo.createProfile(data);
      }

      // The profile itself is already saved to job_seeker_profiles above —
      // this just registers 'job_seeker' in user_roles/users.role so the
      // rest of the app's role-based UI knows this account activated it.
      // No profileData is passed to avoid a duplicate insert conflicting
      // with the row createProfile()/updateProfile() just wrote.
      try {
        await ref.read(authRepositoryProvider).activateRole('job_seeker');
      } catch (_) {}

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job seeker profile saved!'), backgroundColor: Colors.green),
      );
      context.go('/jobs');
    } catch (e) {
      if (!mounted) return;
      final msg = e is ServerException ? e.message : userFacingMessage(e);
      setState(() => _error = msg);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);

    if (user != null) {
      ref.listen(jobSeekerProfileProvider(user.uid), (previous, next) {
        next.whenData((profile) {
          if (_loadedExistingProfile) return;
          setState(() {
            _loadedExistingProfile = true;
            if (profile != null) {
              _prefillFromProfile(profile);
            } else {
              _nameCtrl.text = user.displayName ?? '';
              _phoneCtrl.text = user.phoneNumber;
            }
          });
        });
      });
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        title: const Text('Job Seeker Profile', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: WeAfricaTheme.goldGradient,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(Icons.person_search, color: Color(0xFF0F172A), size: 40),
              ),
              const SizedBox(height: 20),
              const Text(
                'Find Your Next Job',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text(
                'Create your profile so employers can see who they\'re hiring.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Colors.grey),
              ),
              const SizedBox(height: 24),
              TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: 'Full Name *', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 12),
              TextField(controller: _headlineCtrl, decoration: InputDecoration(labelText: 'Headline', hintText: 'e.g. Delivery Driver, 3 years experience', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 12),
              TextField(controller: _locationCtrl, decoration: InputDecoration(labelText: 'Location', hintText: 'e.g. Lilongwe', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 12),
              TextField(controller: _phoneCtrl, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: 'Phone Number', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 12),
              TextField(controller: _skillsCtrl, decoration: InputDecoration(labelText: 'Skills', hintText: 'e.g. Driving, Customer Service, Cooking (comma separated)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 12),
              TextField(controller: _yearsCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: 'Years of Experience', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                    isExpanded: true,
                initialValue: _jobTypePreference,
                decoration: InputDecoration(labelText: 'Looking for', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
                items: const [
                  DropdownMenuItem(value: 'full-time', child: Text('Full-time')),
                  DropdownMenuItem(value: 'part-time', child: Text('Part-time')),
                  DropdownMenuItem(value: 'contract', child: Text('Contract')),
                  DropdownMenuItem(value: 'freelance', child: Text('Freelance')),
                ],
                onChanged: (v) => setState(() => _jobTypePreference = v ?? 'full-time'),
              ),
              const SizedBox(height: 4),
              SwitchListTile(
                value: _isAvailable,
                onChanged: (v) => setState(() => _isAvailable = v),
                contentPadding: EdgeInsets.zero,
                title: const Text('Currently available for work', style: TextStyle(fontSize: 14)),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 20),
              LoadingButton(
                isLoading: _isSubmitting,
                onPressed: _submit,
                label: _existingProfileId != null ? 'Save Changes' : 'Create Profile',
                style: ElevatedButton.styleFrom(
                  backgroundColor: WeAfricaTheme.accent,
                  foregroundColor: const Color(0xFF0F172A),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
