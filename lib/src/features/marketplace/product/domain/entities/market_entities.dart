import 'package:equatable/equatable.dart';

/// Community flag for listing moderation
class CommunityFlag extends Equatable {
  final String id;
  final String productId;
  final String flaggedBy;
  final String
  reason; // fake_scam, already_sold, wrong_category, stock_photo, prohibited, spam
  final String? description;
  final String status; // pending, confirmed, dismissed
  final String? reviewedBy;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  const CommunityFlag({
    required this.id,
    required this.productId,
    required this.flaggedBy,
    required this.reason,
    this.description,
    this.status = 'pending',
    this.reviewedBy,
    this.reviewedAt,
    required this.createdAt,
  });

  String get reasonLabel {
    const labels = {
      'fake_scam': 'Fake / scam',
      'already_sold': 'Already sold',
      'wrong_category': 'Wrong category',
      'stock_photo': 'Stock photo (not real)',
      'prohibited': 'Prohibited item',
      'spam': 'Spam',
    };
    return labels[reason] ?? reason;
  }

  @override
  List<Object?> get props => [id, productId, reason, status];
}

/// Market insight for heat map / trends
class MarketInsight extends Equatable {
  final String id;
  final String countryCode;
  final String? area;
  final String? categoryId;
  final String? categoryName;
  final String period;
  final int totalListings;
  final int totalSold;
  final double avgPrice;
  final double lowestPrice;
  final double highestPrice;
  final double demandChangePercent;
  final String? bestTimeToPost;
  final DateTime recordDate;

  const MarketInsight({
    required this.id,
    this.countryCode = 'KE',
    this.area,
    this.categoryId,
    this.categoryName,
    this.period = 'daily',
    this.totalListings = 0,
    this.totalSold = 0,
    this.avgPrice = 0,
    this.lowestPrice = 0,
    this.highestPrice = 0,
    this.demandChangePercent = 0,
    this.bestTimeToPost,
    required this.recordDate,
  });

  bool get isHot => demandChangePercent >= 20;
  bool get isWarm => demandChangePercent >= 10;
  bool get isCold => demandChangePercent <= -10;

  String get trendLabel {
    if (isHot) return '🔥 Hot';
    if (isWarm) return '📈 Trending';
    if (isCold) return '📉 Cooling';
    return '📊 Stable';
  }

  @override
  List<Object?> get props => [id, area, categoryId, recordDate];
}

/// Safe meetup point
class SafeMeetupPoint extends Equatable {
  final String id;
  final String name;
  final String? description;
  final String? address;
  final String countryCode;
  final String? area;
  final double latitude;
  final double longitude;
  final bool isVerified;

  const SafeMeetupPoint({
    required this.id,
    required this.name,
    this.description,
    this.address,
    this.countryCode = 'KE',
    this.area,
    required this.latitude,
    required this.longitude,
    this.isVerified = false,
  });

  String get distanceLabel {
    // Placeholder — actual distance computed by GPS
    return 'Nearby';
  }

  @override
  List<Object?> get props => [id, name, latitude, longitude];
}

/// Offline listing draft
class OfflineDraft extends Equatable {
  final String id;
  final String userId;
  final Map<String, dynamic> draftData;
  final List<String> imagePaths;
  final DateTime createdAt;
  final DateTime? syncedAt;
  final DateTime? expiresAt;

  const OfflineDraft({
    required this.id,
    required this.userId,
    required this.draftData,
    this.imagePaths = const [],
    required this.createdAt,
    this.syncedAt,
    this.expiresAt,
  });

  bool get isSynced => syncedAt != null;
  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  @override
  List<Object?> get props => [id, userId, createdAt, syncedAt];
}

/// No-show report
class NoShowReport extends Equatable {
  final String id;
  final String orderId;
  final String reportedBy;
  final String reportedUserId;
  final String reportType; // seller_reports_buyer, buyer_reports_seller
  final String? description;
  final String status;
  final bool penaltyApplied;
  final DateTime createdAt;

  const NoShowReport({
    required this.id,
    required this.orderId,
    required this.reportedBy,
    required this.reportedUserId,
    this.reportType = 'seller_reports_buyer',
    this.description,
    this.status = 'pending',
    this.penaltyApplied = false,
    required this.createdAt,
  });

  @override
  List<Object?> get props => [id, orderId, reportedBy, reportedUserId, status];
}
