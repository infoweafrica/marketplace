import 'package:flutter/material.dart';

/// Trust Score badge widget — shows seller trust level
class TrustScoreBadge extends StatelessWidget {
  final int score;
  final double size;
  final bool showLabel;
  final bool compact;
  final bool sellerIsVerified;
  final String sellerVerificationLevel;
  final bool sellerPremiumTrusted;

  const TrustScoreBadge({
    super.key,
    required this.score,
    this.size = 18,
    this.showLabel = true,
    this.compact = false,
    this.sellerIsVerified = false,
    this.sellerVerificationLevel = 'none',
    this.sellerPremiumTrusted = false,
  });

  String get _level {
    if (sellerPremiumTrusted) return '⭐';
    if (sellerVerificationLevel == 'business') return '✅';
    if (sellerVerificationLevel == 'identity' || sellerIsVerified) return '🪪';
    if (score >= 75) return '👍';
    if (score >= 50) return '🆕';
    return '⚠️';
  }

  String get _label {
    if (sellerPremiumTrusted) return 'Premium Trusted';
    if (sellerVerificationLevel == 'business') return 'Business Verified';
    if (sellerVerificationLevel == 'identity' || sellerIsVerified) {
      return 'ID Verified';
    }
    if (score >= 75) return 'Trusted';
    if (score >= 50) return 'New';
    return 'Unverified';
  }

  Color get _color {
    if (sellerPremiumTrusted) return Colors.amber.shade700;
    if (sellerVerificationLevel == 'business') return Colors.green;
    if (sellerVerificationLevel == 'identity' || sellerIsVerified) {
      return Colors.blue;
    }
    if (score >= 75) return Colors.green;
    if (score >= 50) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: _color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          showLabel ? '$_level $score $_label' : '$_level $score',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: _color,
          ),
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(_level, style: TextStyle(fontSize: size * 0.7)),
        if (showLabel) ...[
          const SizedBox(width: 4),
          Text(
            '$score/100 $_label',
            style: TextStyle(
              fontSize: size * 0.7,
              fontWeight: FontWeight.w700,
              color: _color,
            ),
          ),
        ],
      ],
    );
  }
}

/// Full trust score card with breakdown
class TrustScoreCard extends StatelessWidget {
  final int score;
  final Map<String, int>? breakdown;
  final bool isSeller;

  const TrustScoreCard({
    super.key,
    required this.score,
    this.breakdown,
    this.isSeller = true,
  });

  String _getLevel() {
    if (score >= 90) return 'Top Seller';
    if (score >= 75) return 'Trusted Seller';
    if (score >= 50) return 'Good Standing';
    if (score >= 25) return 'New Seller';
    return 'Low Reputation';
  }

  String _getSummary() {
    if (score >= 90) return 'Fast replies, highly reliable';
    if (score >= 75) return 'Consistent and dependable';
    if (score >= 50) return 'Building reputation';
    return 'Limited history';
  }

  IconData _iconForFactor(String key) {
    switch (key) {
      case 'successful_deliveries':
        return Icons.check_circle;
      case 'response_rate_90_plus':
        return Icons.speed;
      case 'verified_id':
        return Icons.verified_user;
      case 'no_disputes_per_50':
        return Icons.gavel;
      case 'account_age_per_year':
        return Icons.calendar_today;
      case 'real_photos':
        return Icons.camera_alt;
      case 'cancellation':
        return Icons.cancel;
      case 'no_show':
        return Icons.person_off;
      default:
        return Icons.star;
    }
  }

  String _labelForFactor(String key) {
    const labels = {
      'successful_deliveries': 'Successful deliveries',
      'response_rate_90_plus': 'Response rate',
      'verified_id': 'Verified ID',
      'no_disputes_per_50': 'No disputes',
      'account_age_per_year': 'Account age',
      'real_photos': 'Real photos only',
      'cancellation': 'Cancellations',
      'no_show': 'No-show events',
    };
    return labels[key] ?? key;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = score >= 75
        ? Colors.green
        : score >= 50
        ? Colors.blue
        : Colors.orange;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_user, color: color, size: 24),
              const SizedBox(width: 8),
              Text(
                isSeller ? 'Seller Trust Score' : 'Buyer Trust Score',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 64,
                      height: 64,
                      child: CircularProgressIndicator(
                        value: score / 100,
                        strokeWidth: 4,
                        backgroundColor: Colors.grey.shade200,
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$score',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                        Text(
                          '/100',
                          style: TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getLevel(),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _getSummary(),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (breakdown != null && breakdown!.isNotEmpty) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 8),
            ...breakdown!.entries.map(
              (e) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  children: [
                    Icon(
                      _iconForFactor(e.key),
                      size: 14,
                      color: e.value >= 0 ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _labelForFactor(e.key),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    Text(
                      e.value >= 0 ? '+${e.value}' : '${e.value}',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: e.value >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
