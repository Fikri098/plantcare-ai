import '../models/common.dart';

class NotificationSchedule {
  const NotificationSchedule({
    required this.id,
    required this.targetType,
    required this.targetId,
    required this.title,
    required this.body,
    required this.scheduledAt,
    required this.enabled,
    required this.notificationId,
    required this.createdAt,
    this.recurrence = 'none',
  });

  final String id;
  final String targetType; // monitoring | care | custom
  final String targetId;
  final String title;
  final String body;
  final DateTime scheduledAt;
  final String recurrence; // none | daily | weekly
  final bool enabled;
  final int notificationId;
  final DateTime createdAt;

  Map<String, Object?> toMap() => {
        'id': id,
        'target_type': targetType,
        'target_id': targetId,
        'title': title,
        'body': body,
        'scheduled_at': dateToDb(scheduledAt),
        'recurrence': recurrence,
        'enabled': enabled ? 1 : 0,
        'notification_id': notificationId,
        'created_at': dateToDb(createdAt),
      };

  factory NotificationSchedule.fromMap(Map<String, Object?> map) => NotificationSchedule(
        id: map['id'] as String,
        targetType: map['target_type'] as String,
        targetId: map['target_id'] as String,
        title: map['title'] as String,
        body: map['body'] as String,
        scheduledAt: parseDate(map['scheduled_at']),
        recurrence: map['recurrence'] as String? ?? 'none',
        enabled: (map['enabled'] as int? ?? 1) == 1,
        notificationId: map['notification_id'] as int? ?? 0,
        createdAt: parseDate(map['created_at']),
      );
}
