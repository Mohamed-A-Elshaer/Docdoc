import 'package:docdoc/features/notifications/domain/entities/app_notification_entity.dart';

abstract class NotificationsRepo {
  List<AppNotificationEntity> get items;
  int get unreadCount;

  Future<void> fetchNotifications();

  Future<void> addNotification({
    required AppNotificationKind kind,
    required int appointmentId,
    DateTime? createdAt,
    int? reminderLeadMinutes,
  });

  Future<void> deleteNotifications({
    required AppNotificationKind kind,
    required int appointmentId,
  });

  Future<void> markAllAsRead();
}
