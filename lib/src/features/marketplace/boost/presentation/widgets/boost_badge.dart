import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/entities/boost.dart';
import '../providers/boost_provider.dart';

/// Shows a ⚡ badge on boosted items in feeds
class BoostBadge extends ConsumerWidget {
  final String targetId;

  /// Optional: provide a pre-fetched boost to avoid async loading
  final Boost? boost;

  const BoostBadge({super.key, required this.targetId, this.boost});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // If we already have the boost data, use it directly
    if (boost != null && boost!.isCurrentlyActive) {
      return _badge(boost!.packageType);
    }

    // Otherwise check from the provider
    final isBoosted = ref.watch(isBoostedProvider(targetId));
    if (!isBoosted) return const SizedBox.shrink();

    return _badge(BoostPackage.basic);
  }

  Widget _badge(BoostPackage pkg) {
    final color = pkg == BoostPackage.mega
        ? Colors.orange
        : pkg == BoostPackage.premium
        ? Colors.amber.shade700
        : pkg == BoostPackage.popular
        ? Colors.deepPurple
        : Colors.blue;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.bolt, size: 12, color: color),
          const SizedBox(width: 2),
          Text(
            'Boosted',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Large featured badge for product detail / listing screens
class FeaturedBadge extends StatelessWidget {
  final BoostPackage packageType;
  final String label;

  const FeaturedBadge({
    super.key,
    required this.packageType,
    this.label = 'Featured',
  });

  @override
  Widget build(BuildContext context) {
    final gradient = packageType == BoostPackage.mega
        ? const LinearGradient(colors: [Colors.orange, Colors.deepOrange])
        : packageType == BoostPackage.premium
        ? const LinearGradient(colors: [Colors.amber, Colors.orange])
        : packageType == BoostPackage.popular
        ? const LinearGradient(colors: [Colors.deepPurple, Colors.purple])
        : const LinearGradient(colors: [Colors.blue, Colors.lightBlue]);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bolt, color: Colors.white, size: 16),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
