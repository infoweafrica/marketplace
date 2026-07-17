import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import 'package:dio/dio.dart';
import '../../domain/entities/notification.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../data/repositories/notification_repository_impl.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepositoryImpl(SupabaseDatabaseDataSource(dio: Dio()));
});

final notificationsProvider =
    FutureProvider.family<List<AppNotification>, String>((ref, userId) {
      return ref.watch(notificationRepositoryProvider).getNotifications(userId);
    });

final unreadCountProvider = FutureProvider.family<int, String>((ref, userId) {
  return ref.watch(notificationRepositoryProvider).getUnreadCount(userId);
});

final unreadNotificationsProvider = StateProvider<int>((ref) => 0);