class AppNotification {
  final String id;
  final String userId;
  final String title;
  final String body;
  final String type; // info, success, warning, error
  final String category; // order, product, job, general
  final bool read;
  final String? actionId;
  final String? actionType;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.userId,
    required this.title,
    this.body = '',
    this.type = 'info',
    this.category = 'general',
    this.read = false,
    this.actionId,
    this.actionType,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      body: json['body'] as String? ?? '',
      type: json['type'] as String? ?? 'info',
      category: json['category'] as String? ?? 'general',
      read: json['read'] as bool? ?? false,
      actionId: json['action_id'] as String?,
      actionType: json['action_type'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }
}
