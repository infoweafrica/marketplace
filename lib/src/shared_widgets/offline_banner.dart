import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/network/network_info.dart';

class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider).valueOrNull ?? true;

    if (isOnline) return const SizedBox.shrink();

    return MaterialBanner(
      content: const Text(
        'You are offline. Showing cached products.',
        style: TextStyle(fontSize: 13),
      ),
      leading: const Icon(Icons.wifi_off, size: 20),
      backgroundColor: Colors.orange.shade50,
      dividerColor: Colors.transparent,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      actions: [
        TextButton(
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentMaterialBanner();
          },
          child: const Text('DISMISS', style: TextStyle(fontSize: 12)),
        ),
      ],
    );
  }
}
