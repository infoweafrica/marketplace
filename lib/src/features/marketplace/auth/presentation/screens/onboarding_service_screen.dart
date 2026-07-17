import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/theme.dart';

class OnboardingServiceScreen extends ConsumerStatefulWidget {
  const OnboardingServiceScreen({super.key});
  @override ConsumerState<OnboardingServiceScreen> createState() => _OnboardingServiceScreenState();
}
class _OnboardingServiceScreenState extends ConsumerState<OnboardingServiceScreen> {
  @override Widget build(BuildContext context) { return Scaffold(backgroundColor: const Color(0xFFF9F9F5), appBar: AppBar(leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')), title: const Text('Service Provider', style: TextStyle(fontWeight: FontWeight.w700))), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(width: 80, height: 80, decoration: BoxDecoration(gradient: WeAfricaTheme.greenGradient, borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.handyman, color: Colors.white, size: 40)), const SizedBox(height: 20), const Text('Offer Services', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)), const SizedBox(height: 8), const Text('List your services and get hired by customers near you.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Colors.grey)), const SizedBox(height: 30), SizedBox(width: double.infinity, height: 52, child: ElevatedButton(onPressed: () => context.go('/services/become-provider'), style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text('Get Started', style: TextStyle(fontWeight: FontWeight.w700))))])))); }
}