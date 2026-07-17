import '../entities/notification.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> getNotifications(
    String userId, {
    bool unreadOnly = false,
    int limit = 50,
  });
  Future<AppNotification> create(Map<String, dynamic> data);
  Future<void> markAsRead(String notificationId);
  Future<void> markAllAsRead(String userId);
  Future<int> getUnreadCount(String userId);
}
