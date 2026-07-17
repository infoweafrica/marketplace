import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/theme.dart';

class OnboardingCreatorScreen extends ConsumerStatefulWidget {
  const OnboardingCreatorScreen({super.key});
  @override
  ConsumerState<OnboardingCreatorScreen> createState() => _OnboardingCreatorScreenState();
}
class _OnboardingCreatorScreenState extends ConsumerState<OnboardingCreatorScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        title: const Text('Creator Profile', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 80, height: 80, decoration: BoxDecoration(gradient: WeAfricaTheme.purpleGradient, borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 40)),
        const SizedBox(height: 20), const Text('Become a Creator', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8), const Text('Share your content, get paid.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Colors.grey)),
        const SizedBox(height: 30),
        SizedBox(width: double.infinity, height: 52, child: ElevatedButton(onPressed: () => context.go('/role-selection'), style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text('Get Started', style: TextStyle(fontWeight: FontWeight.w700)))),
      ]))),
    );
  }
}