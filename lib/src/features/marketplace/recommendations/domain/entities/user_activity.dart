class UserActivity {
  final String id;
  final String userId;
  final ActivityType activityType;
  final TargetType targetType;
  final String? targetId;
  final Map<String, dynamic> metadata;
  final DateTime createdAt;

  const UserActivity({
    required this.id,
    required this.userId,
    required this.activityType,
    required this.targetType,
    this.targetId,
    this.metadata = const {},
    required this.createdAt,
  });

  UserActivity copyWith({
    String? id,
    String? userId,
    ActivityType? activityType,
    TargetType? targetType,
    String? targetId,
    Map<String, dynamic>? metadata,
    DateTime? createdAt,
  }) {
    return UserActivity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      activityType: activityType ?? this.activityType,
      targetType: targetType ?? this.targetType,
      targetId: targetId ?? this.targetId,
      metadata: metadata ?? this.metadata,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

enum ActivityType {
  search,
  view,
  save,
  chat,
  purchase,
  applyJob,
  bookService,
  makeOffer,
  share,
  categoryOpen,
  timeSpent,
  click,
}

enum TargetType {
  product,
  vehicle,
  vehiclePart,
  property,
  job,
  service,
  agriculture,
  business,
  category,
}
