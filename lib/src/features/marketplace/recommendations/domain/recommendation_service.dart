import '../data/recommendation_datasource.dart';
import 'entities/user_activity.dart';

class RecommendationService {
  final RecommendationDatasource _ds;
  RecommendationService(this._ds);

  Future<List<String>> getRecommendations({
    String? userId,
    String? section,
    String? targetType,
  }) async {
    return _ds.getRecommendationIds(userId: userId, section: section, targetType: targetType);
  }

  Future<List<String>> getTrending() async {
    return _ds.getTrendingIds();
  }

  Future<List<String>> getForYou(String userId) async {
    return _ds.getForYouIds(userId);
  }

  Future<List<String>> getSimilarItems({
    required String productId,
    String? userId,
  }) async {
    return [];
  }

  Future<Map<String, List<String>>> getCrossCategoryRecommendations({
    required String categoryId,
    String? userId,
  }) async {
    return {};
  }

  Future<void> track({
    required String userId,
    required String activityType,
    required String targetType,
    String? targetId,
    Map<String, dynamic> metadata = const {},
  }) async {
    final activity = UserActivity(
      id: '',
      userId: userId,
      activityType: _parseActivityType(activityType),
      targetType: _parseTargetType(targetType),
      targetId: targetId,
      metadata: metadata,
      createdAt: DateTime.now(),
    );
    await _ds.logActivity(activity);
  }

  ActivityType _parseActivityType(String value) => ActivityType.values.firstWhere(
    (e) => e.name.toLowerCase() == value.replaceAll('_', '').toLowerCase(),
    orElse: () => ActivityType.view,
  );

  TargetType _parseTargetType(String value) => TargetType.values.firstWhere(
    (e) => e.name.toLowerCase() == value.replaceAll('_', '').toLowerCase(),
    orElse: () => TargetType.product,
  );
}