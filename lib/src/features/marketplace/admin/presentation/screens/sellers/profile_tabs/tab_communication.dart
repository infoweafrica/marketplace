import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/admin_stats.dart';
import '../../../widgets/seller_widgets.dart';
import '../seller_dialogs.dart';

class TabCommunication extends ConsumerWidget {
  final AdminUser seller;
  const TabCommunication({super.key, required this.seller});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DataCard(
          title: 'Send Communication',
          children: [
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionButton(
                  label: 'Send Notification',
                  icon: Icons.notifications,
                  color: const Color(0xFF3B82F6),
                  onPressed: () => showSendMessageDialog(
                    context,
                    ref,
                    seller,
                    'notification',
                    'Send Notification',
                  ),
                ),
                ActionButton(
                  label: 'Send Warning',
                  icon: Icons.warning_amber,
                  color: Colors.orange,
                  outlined: true,
                  onPressed: () => showSendMessageDialog(
                    context,
                    ref,
                    seller,
                    'warning',
                    'Send Warning',
                  ),
                ),
                ActionButton(
                  label: 'Verify Request',
                  icon: Icons.verified_user,
                  color: const Color(0xFF22C55E),
                  outlined: true,
                  onPressed: () => showSendMessageDialog(
                    context,
                    ref,
                    seller,
                    'verification_request',
                    'Send Verification Request',
                  ),
                ),
                ActionButton(
                  label: 'Promotion Offer',
                  icon: Icons.local_offer,
                  color: const Color(0xFF8B5CF6),
                  outlined: true,
                  onPressed: () => showSendMessageDialog(
                    context,
                    ref,
                    seller,
                    'promotion',
                    'Send Promotion Offer',
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        DataCard(
          title: 'Recent Communications',
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              child: const Column(
                children: [
                  Icon(Icons.chat_bubble_outline, size: 40, color: Colors.grey),
                  SizedBox(height: 8),
                  Text(
                    'Communication history will appear here',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
