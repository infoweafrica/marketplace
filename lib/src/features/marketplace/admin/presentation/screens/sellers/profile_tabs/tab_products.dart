import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../domain/entities/admin_stats.dart';
import '../../../widgets/seller_widgets.dart';

class TabProducts extends ConsumerWidget {
  final AdminUser seller;
  const TabProducts({super.key, required this.seller});

  static String _name(AdminUser s) =>
      s.displayName ??
      s.businessName ??
      (s.phoneNumber.isNotEmpty ? s.phoneNumber : 'Unknown');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = seller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _stat(
                'Total Products',
                s.productsCount,
                Icons.inventory,
                const Color(0xFF3B82F6),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                'Approved',
                s.approvedProducts,
                Icons.check_circle,
                const Color(0xFF22C55E),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                'Pending',
                s.pendingProducts,
                Icons.pending,
                const Color(0xFFF59E0B),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                'Rejected',
                s.rejectedProducts,
                Icons.cancel,
                const Color(0xFFEF4444),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _stat(
                'Sponsored',
                s.sponsoredProducts,
                Icons.auto_awesome,
                const Color(0xFF8B5CF6),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                'Featured',
                s.featuredProducts,
                Icons.star,
                const Color(0xFFF59E0B),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                'Hidden',
                s.hiddenProducts,
                Icons.visibility_off,
                const Color(0xFF6B7280),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _stat(
                'Deleted',
                s.deletedProducts,
                Icons.delete,
                const Color(0xFFEF4444),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        DataCard(
          title: 'Seller Products',
          children: [
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.link, color: Color(0xFF3B82F6)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Product history links directly to the Products module',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'View all ${s.productsCount} products for ${_name(s)} in the Products management screen, filtered by seller.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ActionButton(
                    label: 'Open Products',
                    icon: Icons.open_in_new,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _stat(String label, int value, IconData icon, Color color) => DataCard(
    padding: const EdgeInsets.all(12),
    children: [
      Row(
        children: [
          Icon(icon, color: color, size: 18),
          const Spacer(),
          Text(
            value.toString(),
            style: TextStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(label, style: TextStyle(fontSize: 10, color: Colors.grey.shade500)),
    ],
  );
}
