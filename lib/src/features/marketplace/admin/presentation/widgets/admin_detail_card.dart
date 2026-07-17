import 'package:flutter/material.dart';

/// A record for a detail item with label, value, and optional highlight/warning
class AdminDetailItem {
  final String label;
  final String value;
  final bool highlight;
  final bool warning;
  final Widget? trailing;

  const AdminDetailItem({
    required this.label,
    required this.value,
    this.highlight = false,
    this.warning = false,
    this.trailing,
  });
}

/// A reusable card to display key-value detail pairs
class AdminDetailCard extends StatelessWidget {
  final String title;
  final List<AdminDetailItem> items;
  final Widget? headerAction;

  const AdminDetailCard({
    super.key,
    required this.title,
    required this.items,
    this.headerAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.primary,
                  ),
                ),
                if (headerAction != null) ...[const Spacer(), headerAction!],
              ],
            ),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 12),
              ...items.map(
                (item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 140,
                        child: Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          item.value,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: item.warning
                                ? Colors.red
                                : (item.highlight
                                      ? Colors.green
                                      : theme.colorScheme.onSurface),
                          ),
                        ),
                      ),
                      if (item.trailing != null) item.trailing!,
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
