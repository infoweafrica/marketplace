import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/admin_stats.dart';
import '../../../widgets/seller_widgets.dart';
import '../seller_dialogs.dart';

class TabReports extends ConsumerWidget {
  final AdminUser seller;
  const TabReports({super.key, required this.seller});

  static String _name(AdminUser s) =>
      s.displayName ??
      s.businessName ??
      (s.phoneNumber.isNotEmpty ? s.phoneNumber : 'Unknown');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = seller;
    final total =
        s.scamReports +
        s.counterfeitReports +
        s.abuseReports +
        s.spamReports +
        s.fraudReports;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: total > 0
                ? Colors.red.withValues(alpha: 0.06)
                : Colors.green.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: total > 0
                  ? Colors.red.withValues(alpha: 0.2)
                  : Colors.green.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Icon(
                total > 0 ? Icons.warning : Icons.check_circle,
                color: total > 0 ? Colors.red : Colors.green,
                size: 36,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      total > 0
                          ? '$total Report${total == 1 ? '' : 's'} Against Seller'
                          : 'No Reports',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: total > 0 ? Colors.red : Colors.green,
                      ),
                    ),
                    Text(
                      total > 0
                          ? 'Reports require admin review'
                          : 'Seller has a clean record',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _reportCard(
                'Scam',
                s.scamReports,
                Icons.report,
                Colors.red,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _reportCard(
                'Counterfeit',
                s.counterfeitReports,
                Icons.fact_check,
                Colors.orange,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _reportCard(
                'Abuse',
                s.abuseReports,
                Icons.gavel,
                const Color(0xFF8B5CF6),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _reportCard(
                'Spam',
                s.spamReports,
                Icons.mark_email_unread,
                const Color(0xFF06B6D4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _reportCard(
                'Fraud',
                s.fraudReports,
                Icons.shield,
                Colors.red,
              ),
            ),
            const SizedBox(width: 8),
            const Expanded(child: SizedBox()),
          ],
        ),
        if (total > 0) ...[
          const SizedBox(height: 20),
          DataCard(
            title: 'Enforcement Actions',
            children: [
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionButton(
                    label: 'Warn Seller',
                    icon: Icons.warning_amber,
                    color: Colors.orange,
                    onPressed: () => showWarnSellerDialog(context, ref, s),
                  ),
                  ActionButton(
                    label: 'Suspend Seller',
                    icon: Icons.block,
                    color: Colors.red,
                    outlined: true,
                    onPressed: () => showSuspendSellerDialog(context, ref, s),
                  ),
                  ActionButton(
                    label: 'Ban Seller',
                    icon: Icons.do_not_disturb,
                    color: const Color(0xFF7C3AED),
                    outlined: true,
                    onPressed: () => showBanSellerDialog(context, ref, s),
                  ),
                  ActionButton(
                    label: 'Dismiss Reports',
                    icon: Icons.check_circle,
                    color: Colors.green,
                    onPressed: () => showDismissReportsDialog(context, ref, s),
                  ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _reportCard(String label, int count, IconData icon, Color color) {
    return DataCard(
      padding: const EdgeInsets.all(14),
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 20),
            const Spacer(),
            Text(
              count.toString(),
              style: TextStyle(
                color: count > 0 ? color : Colors.grey,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          '$label Reports',
          style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
        ),
      ],
    );
  }
}
