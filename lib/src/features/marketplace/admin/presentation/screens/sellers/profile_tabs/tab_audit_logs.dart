import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/admin_stats.dart';
import '../../../widgets/seller_widgets.dart';

class TabAuditLogs extends ConsumerWidget {
  final AdminUser seller;
  const TabAuditLogs({super.key, required this.seller});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = const [
      {
        'admin': 'Admin Sarah',
        'action': 'Verification Approved',
        'reason': 'All documents verified',
        'date': '2026-06-08 14:30',
      },
      {
        'admin': 'Admin James',
        'action': 'Seller Suspended',
        'reason': 'Multiple scam reports',
        'date': '2026-06-05 09:15',
      },
      {
        'admin': 'System',
        'action': 'Products Deleted',
        'reason': 'Terms violation',
        'date': '2026-06-01 16:45',
      },
      {
        'admin': 'Admin Sarah',
        'action': 'Subscription Changed',
        'reason': 'Upgraded to Gold',
        'date': '2026-05-28 11:00',
      },
      {
        'admin': 'System',
        'action': 'Reports Resolved',
        'reason': 'False reports dismissed',
        'date': '2026-05-20 08:30',
      },
    ];

    return DataCard(
      title: 'Audit Trail',
      children: [
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFFF8FAFC)),
            columns: const [
              DataColumn(
                label: Text(
                  'Admin',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Action',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Reason',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
              DataColumn(
                label: Text(
                  'Date',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                ),
              ),
            ],
            rows: logs.map((log) {
              return DataRow(
                cells: [
                  DataCell(
                    Text(
                      log['admin'] ?? '',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  DataCell(_actionChip(log['action'] ?? '')),
                  DataCell(
                    Text(
                      log['reason'] ?? '',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  DataCell(
                    Text(
                      log['date'] ?? '',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _actionChip(String action) {
    final (color, icon) = switch (action.toLowerCase()) {
      String a when a.contains('verified') || a.contains('approved') => (
        Colors.green,
        Icons.check_circle,
      ),
      String a when a.contains('suspended') || a.contains('ban') => (
        Colors.red,
        Icons.block,
      ),
      String a when a.contains('deleted') => (Colors.red, Icons.delete),
      String a when a.contains('resolved') => (Colors.blue, Icons.check),
      String a when a.contains('subscription') => (
        const Color(0xFF8B5CF6),
        Icons.card_membership,
      ),
      _ => (Colors.grey, Icons.info),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          action,
          style: TextStyle(
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
