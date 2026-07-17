import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:weafrica_marketplace/src/features/marketplace/auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/notification.dart';
import '../providers/notification_provider.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final userId = user?.uid ?? '';
    final notifsAsync = ref.watch(notificationsProvider(userId));
    final unreadCount = ref.watch(unreadCountProvider(userId));
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        leading: BackButton(),
        title: const Text('Notifications'),
        actions: [
          if (unreadCount.valueOrNull != null && unreadCount.valueOrNull! > 0)
            TextButton.icon(
              onPressed: () {
                ref.read(notificationRepositoryProvider).markAllAsRead(userId);
                ref.invalidate(notificationsProvider(userId));
                ref.invalidate(unreadCountProvider(userId));
              },
              icon: const Icon(Icons.done_all, size: 18),
              label: const Text('Mark all read'),
            ),
        ],
      ),
      body: notifsAsync.when(
        data: (notifs) {
          if (notifs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_none,
                    size: 64,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No notifications yet',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: notifs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) =>
                _buildNotifCard(context, notifs[index], theme, ref, userId),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
      ),
    );
  }

  Widget _buildNotifCard(
    BuildContext context,
    AppNotification notif,
    ThemeData theme,
    WidgetRef ref,
    String userId,
  ) {
    final icon = switch (notif.category) {
      'product' => Icons.inventory_2,
      'order' => Icons.receipt,
      'job' => Icons.work,
      _ => Icons.notifications,
    };

    final typeColor = switch (notif.type) {
      'success' => Colors.green,
      'warning' => Colors.orange,
      'error' => Colors.red,
      _ => theme.colorScheme.primary,
    };

    return Card(
      color: notif.read
          ? null
          : theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: typeColor.withValues(alpha: 0.15),
          child: Icon(icon, color: typeColor, size: 20),
        ),
        title: Text(
          notif.title,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(notif.body, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(
              _timeAgo(notif.createdAt),
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        trailing: !notif.read
            ? IconButton(
                icon: const Icon(Icons.check, size: 18, color: Colors.green),
                tooltip: 'Mark as read',
                onPressed: () {
                  ref.read(notificationRepositoryProvider).markAsRead(notif.id);
                  ref.invalidate(notificationsProvider(userId));
                  ref.invalidate(unreadCountProvider(userId));
                },
              )
            : null,
        onTap: () => _handleTap(context, ref, notif, userId),
      ),
    );
  }

  void _handleTap(BuildContext context, WidgetRef ref, AppNotification notif, String userId) {
    if (!notif.read) {
      ref.read(notificationRepositoryProvider).markAsRead(notif.id);
      ref.invalidate(notificationsProvider(userId));
      ref.invalidate(unreadCountProvider(userId));
    }
    final actionId = notif.actionId;
    switch (notif.actionType) {
      case 'chat':
        if (actionId != null) context.push('/chat/$actionId');
        break;
      case 'product':
        if (actionId != null) context.push('/product/$actionId');
        break;
      case 'order':
        context.push('/orders');
        break;
      case 'application':
        context.push('/my-applications');
        break;
    }
  }

  String _timeAgo(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inDays > 30) return '${diff.inDays ~/ 30}mo ago';
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'just now';
  }
}
