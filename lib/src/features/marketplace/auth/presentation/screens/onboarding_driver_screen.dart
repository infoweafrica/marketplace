import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/theme.dart';

class OnboardingDriverScreen extends ConsumerStatefulWidget {
  const OnboardingDriverScreen({super.key});
  @override
  ConsumerState<OnboardingDriverScreen> createState() => _OnboardingDriverScreenState();
}
class _OnboardingDriverScreenState extends ConsumerState<OnboardingDriverScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F5),
      appBar: AppBar(
        leading: BackButton(onPressed: () => context.canPop() ? context.pop() : context.go('/')),
        title: const Text('Driver Profile', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Container(width: 80, height: 80, decoration: BoxDecoration(gradient: WeAfricaTheme.goldGradient, borderRadius: BorderRadius.circular(24)), child: const Icon(Icons.local_shipping, color: Color(0xFF0F172A), size: 40)),
        const SizedBox(height: 20), const Text('Become a Driver', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8), const Text('Deliver products and earn money on your schedule.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, color: Colors.grey)),
        const SizedBox(height: 30),
        SizedBox(width: double.infinity, height: 52, child: ElevatedButton(onPressed: () => context.go('/drivers/become-driver'), style: ElevatedButton.styleFrom(backgroundColor: WeAfricaTheme.accent, foregroundColor: const Color(0xFF0F172A), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))), child: const Text('Get Started', style: TextStyle(fontWeight: FontWeight.w700)))),
      ]))),
    );
  }
}