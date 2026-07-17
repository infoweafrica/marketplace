import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/network/supabase_database_datasource.dart';
import '../domain/entities/user_activity.dart';

/// Real Supabase-backed recommendations. Previously every method here
/// returned an empty list unconditionally, so "Trending" and "Recommended
/// For You" silently fell back to the plain nearby-products feed for every
/// user, with no personalization actually happening.
class RecommendationDatasource {
  final SupabaseDatabaseDataSource _db;

  RecommendationDatasource({SupabaseDatabaseDataSource? db})
    : _db = db ?? SupabaseDatabaseDataSource(dio: Dio());

  /// Trending: real products ranked by view_count, an actual engagement
  /// signal already tracked on the products table.
  Future<List<String>> getTrendingIds({int limit = 10}) async {
    try {
      final rows = await _db.fetch(
        'products',
        columns: const ['id'],
        filters: const {'is_available': 'eq.true'},
        orderBy: 'view_count.desc',
        limit: limit,
      );
      return rows.map((r) => r['id'] as String).toList();
    } catch (_) {
      return [];
    }
  }

  /// For You: looks at the signed-in user's recent view/save/purchase
  /// activity to find the category they engage with most, then returns
  /// fresh listings from that category. Falls back to trending for
  /// signed-out users or anyone with no activity history yet.
  Future<List<String>> getForYouIds(String userId, {int limit = 10}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || userId == 'anonymous') {
      return getTrendingIds(limit: limit);
    }

    try {
      final activity = await _db.fetch(
        'user_activities',
        columns: const ['metadata'],
        filters: {
          'user_id': 'eq.${user.uid}',
          'activity_type': 'in.(view,save,purchase)',
        },
        orderBy: 'created_at.desc',
        limit: 30,
      );

      final categoryVotes = <String, int>{};
      for (final row in activity) {
        final metadata = row['metadata'] as Map<String, dynamic>?;
        final category = metadata?['category_name'] as String?;
        if (category != null && category.isNotEmpty) {
          categoryVotes[category] = (categoryVotes[category] ?? 0) + 1;
        }
      }

      if (categoryVotes.isEmpty) return getTrendingIds(limit: limit);

      final topCategory = categoryVotes.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;

      final rows = await _db.fetch(
        'products',
        columns: const ['id'],
        filters: {
          'category_name': 'eq.$topCategory',
          'is_available': 'eq.true',
        },
        orderBy: 'created_at.desc',
        limit: limit,
      );
      if (rows.isEmpty) return getTrendingIds(limit: limit);
      return rows.map((r) => r['id'] as String).toList();
    } catch (_) {
      return getTrendingIds(limit: limit);
    }
  }

  Future<List<String>> getRecommendationIds({
    String? userId,
    String? section,
    String? targetType,
  }) async {
    if (userId == null || userId == 'anonymous') {
      return getTrendingIds();
    }
    return getForYouIds(userId);
  }

  /// Writes a behavioral signal to user_activities, which getForYouIds
  /// reads back to build the category-interest vote above. A failed write
  /// here is swallowed deliberately — logging shouldn't break the UI the
  /// user is actively using.
  Future<void> logActivity(UserActivity activity) async {
    try {
      await _db.insert('user_activities', {
        'user_id': activity.userId,
        'activity_type': _activityTypeValue(activity.activityType),
        'target_type': _targetTypeValue(activity.targetType),
        if (activity.targetId != null) 'target_id': activity.targetId,
        'metadata': activity.metadata,
        'created_at': activity.createdAt.toIso8601String(),
      });
    } catch (_) {
      // Best-effort; see doc comment above.
    }
  }

  String _activityTypeValue(ActivityType type) => switch (type) {
    ActivityType.search => 'search',
    ActivityType.view => 'view',
    ActivityType.save => 'save',
    ActivityType.chat => 'chat',
    ActivityType.purchase => 'purchase',
    ActivityType.applyJob => 'apply_job',
    ActivityType.bookService => 'book_service',
    ActivityType.makeOffer => 'make_offer',
    ActivityType.share => 'share',
    ActivityType.categoryOpen => 'category_open',
    ActivityType.timeSpent => 'time_spent',
    ActivityType.click => 'click',
  };

  String _targetTypeValue(TargetType type) => switch (type) {
    TargetType.product => 'product',
    TargetType.vehicle => 'vehicle',
    TargetType.vehiclePart => 'vehicle_part',
    TargetType.property => 'property',
    TargetType.job => 'job',
    TargetType.service => 'service',
    TargetType.agriculture => 'agriculture',
    TargetType.business => 'business',
    TargetType.category => 'category',
  };
}
