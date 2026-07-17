import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/admin_stats.dart';
import '../../../widgets/seller_widgets.dart';

class TabAnalytics extends ConsumerWidget {
  final AdminUser seller;
  const TabAnalytics({super.key, required this.seller});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _chartCard(
          'Listings Growth',
          Icons.trending_up,
          const Color(0xFF22C55E),
          'Monthly listing trend',
        ),
        const SizedBox(height: 12),
        _chartCard(
          'Views Growth',
          Icons.visibility,
          const Color(0xFF3B82F6),
          'Page view analytics',
        ),
        const SizedBox(height: 12),
        _chartCard(
          'Revenue Growth',
          Icons.attach_money,
          const Color(0xFF8B5CF6),
          'Revenue over time',
        ),
        const SizedBox(height: 16),
        DataCard(
          title: 'Top Categories & Districts',
          children: [
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.analytics_outlined,
                    size: 48,
                    color: Color(0xFF6366F1),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Analytics charts will render here\nwith actual seller data',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Top Categories | Top Districts | Promotion Usage',
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF6366F1),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _chartCard(String title, IconData icon, Color color, String subtitle) {
    return DataCard(
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          height: 120,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.05),
                color.withValues(alpha: 0.02),
              ],
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Icon(icon, color: color.withValues(alpha: 0.3), size: 48),
          ),
        ),
      ],
    );
  }
}
