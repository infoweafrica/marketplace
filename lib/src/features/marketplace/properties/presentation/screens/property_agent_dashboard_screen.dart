import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/property.dart';
import '../providers/property_provider.dart';

class PropertyAgentDashboardScreen extends ConsumerWidget {
  const PropertyAgentDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final propertiesAsync = ref.watch(agentPropertiesProvider(user?.uid ?? ''));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        title: const Text('Property Agent Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'List a Property',
            onPressed: () => context.push('/property-agent/add-property'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => ref.read(authNotifierProvider.notifier).signOut(),
          ),
        ],
      ),
      body: propertiesAsync.when(
        data: (properties) {
          if (properties.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.home_work_outlined,
                    size: 64,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No properties listed yet',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'List your first property',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => context.push('/property-agent/add-property'),
                    icon: const Icon(Icons.add),
                    label: const Text('List a Property'),
                  ),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async =>
                ref.invalidate(agentPropertiesProvider(user?.uid ?? '')),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: properties.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) =>
                  _PropertyCard(property: properties[index], theme: theme),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }
}

class _PropertyCard extends ConsumerWidget {
  final Property property;
  final ThemeData theme;
  const _PropertyCard({required this.property, required this.theme});

  (String, Color) _statusInfo() {
    if (property.isSoldOrRented) {
      return (property.isForRent ? 'Rented' : 'Sold', Colors.blueGrey);
    }
    if (property.isRejected) return ('Rejected', Colors.red);
    if (property.moderationStatus == 'approved') return ('Live', Colors.green);
    return ('Pending Review', Colors.orange);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove this listing?'),
        content: Text('"${property.title}" will no longer be visible to buyers.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(propertyRepositoryProvider).deletePropertyListing(property.id);
    ref.invalidate(agentPropertiesProvider(property.agentId));
  }

  Future<void> _markAsSoldOrRented(WidgetRef ref) async {
    await ref.read(propertyRepositoryProvider).updatePropertyListing(
      property.id,
      {'is_sold_or_rented': true},
    );
    ref.invalidate(agentPropertiesProvider(property.agentId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (statusLabel, statusColor) = _statusInfo();
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push('/property-agent/properties/${property.id}/inquiries', extra: property.title),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      property.title,
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      statusLabel,
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: statusColor),
                    ),
                  ),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert),
                    onSelected: (action) {
                      switch (action) {
                        case 'inquiries':
                          context.push('/property-agent/properties/${property.id}/inquiries', extra: property.title);
                          break;
                        case 'edit':
                          context.push('/property-agent/add-property', extra: property);
                          break;
                        case 'sold':
                          _markAsSoldOrRented(ref);
                          break;
                        case 'delete':
                          _confirmDelete(context, ref);
                          break;
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'inquiries', child: Text('View Inquiries')),
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      if (!property.isSoldOrRented)
                        PopupMenuItem(value: 'sold', child: Text(property.isForRent ? 'Mark as Rented' : 'Mark as Sold')),
                      const PopupMenuItem(value: 'delete', child: Text('Remove', style: TextStyle(color: Colors.red))),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${property.propertyType[0].toUpperCase()}${property.propertyType.substring(1)} · ${property.isForRent ? 'For Rent' : 'For Sale'}',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 4),
              Text(
                '${property.currency} ${property.price.toStringAsFixed(0)}',
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              _InquirySummary(propertyId: property.id),
            ],
          ),
        ),
      ),
    );
  }
}

class _InquirySummary extends ConsumerWidget {
  final String propertyId;
  const _InquirySummary({required this.propertyId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inquiriesAsync = ref.watch(propertyInquiriesProvider(propertyId));
    return inquiriesAsync.when(
      data: (inquiries) {
        if (inquiries.isEmpty) {
          return Text(
            'No inquiries yet',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          );
        }
        final byStage = <String, int>{};
        for (final i in inquiries) {
          byStage[i.status] = (byStage[i.status] ?? 0) + 1;
        }
        return Wrap(
          spacing: 8,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${inquiries.length} inquir${inquiries.length == 1 ? 'y' : 'ies'}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            for (final entry in byStage.entries) _stageChip(entry.key, entry.value),
          ],
        );
      },
      loading: () => const SizedBox(height: 14, width: 14, child: CircularProgressIndicator(strokeWidth: 2)),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _stageChip(String stage, int count) {
    final color = switch (stage) {
      'replied' => Colors.blue,
      'scheduled_viewing' => Colors.purple,
      'closed' => Colors.green,
      _ => Colors.grey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
      child: Text(
        '${stage.replaceAll('_', ' ')}: $count',
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color),
      ),
    );
  }
}
