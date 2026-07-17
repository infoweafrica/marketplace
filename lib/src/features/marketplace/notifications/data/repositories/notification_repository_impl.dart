import 'package:weafrica_marketplace/src/core/network/supabase_database_datasource.dart';
import '../../domain/entities/notification.dart';
import '../../domain/repositories/notification_repository.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final SupabaseDatabaseDataSource _supabase;
  static const _table = 'notifications';

  NotificationRepositoryImpl(this._supabase);

  @override
  Future<List<AppNotification>> getNotifications(
    String userId, {
    bool unreadOnly = false,
    int limit = 50,
  }) async {
    final filters = <String, String>{'user_id': 'eq.$userId'};
    if (unreadOnly) filters['read'] = 'eq.false';
    final rows = await _supabase.fetch(
      _table,
      filters: filters,
      orderBy: 'created_at.desc',
      limit: limit,
    );
    return rows.map((r) => AppNotification.fromJson(r)).toList();
  }

  @override
  Future<AppNotification> create(Map<String, dynamic> data) async {
    final row = await _supabase.insert(_table, {
      ...data,
      'read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
    return AppNotification.fromJson(row);
  }

  @override
  Future<void> markAsRead(String notificationId) async {
    await _supabase.update(_table, notificationId, {'read': true});
  }

  @override
  Future<void> markAllAsRead(String userId) async {
    final rows = await _supabase.fetch(
      _table,
      filters: {'user_id': 'eq.$userId', 'read': 'eq.false'},
      limit: 100,
    );
    for (final row in rows) {
      await _supabase.update(_table, row['id'] as String, {'read': true});
    }
  }

  @override
  Future<int> getUnreadCount(String userId) async {
    return _supabase.count(
      _table,
      filters: {'user_id': 'eq.$userId', 'read': 'eq.false'},
    );
  }
}
