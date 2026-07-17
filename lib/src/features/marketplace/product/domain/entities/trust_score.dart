import 'package:equatable/equatable.dart';

/// Trust Score entity for sellers and buyers
class TrustScore extends Equatable {
  final String userId;
  final int score; // 0-100
  final Map<String, int> breakdown;
  final int successfulDeliveries;
  final double responseRate; // 0.0-1.0
  final bool idVerified;
  final int disputeFreeCount; // transactions without disputes
  final int accountAgeYears;
  final bool realPhotosOnly;
  final int cancellationCount;
  final int noShowCount;
  final DateTime lastUpdated;

  const TrustScore({
    required this.userId,
    required this.score,
    required this.breakdown,
    this.successfulDeliveries = 0,
    this.responseRate = 1.0,
    this.idVerified = false,
    this.disputeFreeCount = 0,
    this.accountAgeYears = 0,
    this.realPhotosOnly = true,
    this.cancellationCount = 0,
    this.noShowCount = 0,
    required this.lastUpdated,
  });

  String get level {
    if (score >= 90) return 'Top seller';
    if (score >= 75) return 'Trusted';
    if (score >= 50) return 'Good';
    if (score >= 25) return 'New';
    return 'Low';
  }

  String get levelEmoji {
    if (score >= 90) return '⭐';
    if (score >= 75) return '✅';
    if (score >= 50) return '👍';
    if (score >= 25) return '🆕';
    return '⚠️';
  }

  @override
  List<Object?> get props => [userId, score, lastUpdated];
}

/// Buyer trust entity
class BuyerTrustScore extends Equatable {
  final String userId;
  final int score; // 0-100
  final int successfulPickups;
  final double onTimeArrivalRate; // 0.0-1.0
  final int noDisputes;
  final bool idVerified;
  final int cancellationCount;
  final int noShowCount;
  final DateTime lastUpdated;

  const BuyerTrustScore({
    required this.userId,
    required this.score,
    this.successfulPickups = 0,
    this.onTimeArrivalRate = 1.0,
    this.noDisputes = 0,
    this.idVerified = false,
    this.cancellationCount = 0,
    this.noShowCount = 0,
    required this.lastUpdated,
  });

  String get pickupReliabilityLabel =>
      '${(onTimeArrivalRate * 100).toInt()}% ($successfulPickups successful)';

  @override
  List<Object?> get props => [userId, score, lastUpdated];
}
