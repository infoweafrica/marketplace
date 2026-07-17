import '../domain/entities/boost.dart';

abstract class BoostRepository {
  /// Create a boost record (payment happens separately)
  Future<Boost> createBoost(Boost boost, {required String phoneNumber});

  /// Activate boost after payment confirmed
  Future<void> activateBoost(String boostId);

  /// Get active boost for a specific target
  Future<Boost?> getActiveBoost(BoostTargetType targetType, String targetId);

  /// Get all active boosts (for feed ranking)
  Future<List<Boost>> getActiveBoosts({int limit = 50, int offset = 0});

  /// Get user's boosts
  Future<List<Boost>> getUserBoosts(String userId);

  /// Count active boosts for rate limiting
  Future<int> getActiveBoostCount(String userId);
}
