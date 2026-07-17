import 'package:flutter/material.dart';

/// Delivery risk badge widget
class DeliveryRiskBadge extends StatelessWidget {
  final String riskLevel; // low, medium, high
  final String? recommendation;
  final double price;
  final String currency;
  final bool hasSafeMeetup;
  final String? safeMeetupName;
  final double? meetupDistance; // meters

  const DeliveryRiskBadge({
    super.key,
    required this.riskLevel,
    this.recommendation,
    required this.price,
    required this.currency,
    this.hasSafeMeetup = false,
    this.safeMeetupName,
    this.meetupDistance,
  });

  Color get _color {
    switch (riskLevel) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.green;
    }
  }

  String get _emoji {
    switch (riskLevel) {
      case 'high':
        return '⚠️';
      case 'medium':
        return '🟡';
      case 'low':
        return '🟢';
      default:
        return '🟢';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rec = recommendation ?? _defaultRecommendation();

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(_emoji, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DELIVERY RISK: ${riskLevel.toUpperCase()}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: _color,
                    ),
                  ),
                  Text(
                    rec,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (hasSafeMeetup && safeMeetupName != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.security, color: Colors.green, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This seller accepts meetups at:\n$safeMeetupName${meetupDistance != null ? ' (${(meetupDistance! / 1000).toStringAsFixed(1)}km)' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _defaultRecommendation() {
    if (riskLevel == 'high') return 'Pickup + inspection recommended';
    if (riskLevel == 'medium') return 'Delivery OK with photos';
    return 'Delivery fine';
  }
}

/// Flag product bottom sheet
class FlagProductSheet extends StatelessWidget {
  final String productId;
  final String productName;

  const FlagProductSheet({
    super.key,
    required this.productId,
    required this.productName,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Report this listing',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            productName,
            style: theme.textTheme.bodySmall?.copyWith(color: Colors.grey),
          ),
          const SizedBox(height: 20),
          ...[
            'Fake / scam',
            'Already sold',
            'Wrong category',
            'Stock photo (not real)',
            'Prohibited item',
            'Spam',
          ].map(
            (reason) => ListTile(
              leading: const Icon(Icons.flag_outlined, size: 20),
              title: Text(reason, style: theme.textTheme.bodyMedium),
              trailing: const Icon(Icons.chevron_right, size: 18),
              onTap: () {
                Navigator.pop(context, reason);
              },
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
