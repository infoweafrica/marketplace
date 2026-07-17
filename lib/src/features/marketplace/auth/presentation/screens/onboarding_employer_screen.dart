import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/auth_provider.dart';

class OnboardingEmployerScreen extends ConsumerStatefulWidget {
  const OnboardingEmployerScreen({super.key});
  @override
  ConsumerState<OnboardingEmployerScreen> createState() =>
      _OnboardingEmployerScreenState();
}

class _OnboardingEmployerScreenState
    extends ConsumerState<OnboardingEmployerScreen> {
  final _nameCtrl = TextEditingController();
  final _industryCtrl = TextEditingController();
  final _websiteCtrl = TextEditingController();
  bool _loading = false;
  @override
  void dispose() {
    _nameCtrl.dispose();
    _industryCtrl.dispose();
    _websiteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Hire Talent'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.business, size: 48, color: Colors.deepPurple),
              const SizedBox(height: 16),
              Text(
                'Tell us about your company',
                style: t.textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              Text(
                '20 seconds — add details later',
                style: t.textTheme.bodySmall?.copyWith(color: Colors.grey),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Company Name',
                  hintText: 'Acme Corp',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.business),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _industryCtrl,
                decoration: const InputDecoration(
                  labelText: 'Industry',
                  hintText: 'Technology, Finance...',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _websiteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Website (optional)',
                  hintText: 'acme.com',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.language),
                ),
                keyboardType: TextInputType.url,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _loading
                    ? null
                    : () async {
                        setState(() => _loading = true);
                        await ref
                            .read(authRepositoryProvider)
                            .activateRole(
                              'employer',
                              profileData: {
                                'company_name': _nameCtrl.text,
                                'industry': _industryCtrl.text,
                                'website': _websiteCtrl.text,
                              },
                            );
                        if (mounted) context.go('/employer');
                      },
                icon: const Icon(Icons.check),
                label: const Text('Post Your First Job'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
