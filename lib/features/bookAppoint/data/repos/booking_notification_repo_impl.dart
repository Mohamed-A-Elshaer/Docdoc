import 'dart:developer';

import 'package:docdoc/core/services/database_service.dart';
import 'package:docdoc/core/services/get_it_service.dart';
import 'package:docdoc/core/services/local_notifications_service.dart';
import 'package:docdoc/core/services/login_session_service.dart';
import 'package:docdoc/core/utils/backend_endpoint.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/appointment_reminder_notification_entity.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/booking_success_notification_entity.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/cancellation_success_notification_entity.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/reschedule_success_notification_entity.dart';
import 'package:docdoc/features/bookAppoint/domain/repos/booking_notification_repo.dart';
import 'package:docdoc/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:docdoc/features/notifications/domain/repos/notifications_repo.dart';

class BookingNotificationRepoImpl implements BookingNotificationRepo {
  @override
  Future<void> showBookingSuccess({
    required String doctorName,
    required int notificationId,
    int? appointmentId,
    DateTime? appointmentStart,
  }) async {
    final notification =
        BookingSuccessNotificationEntity.fromDoctorName(doctorName);
    await _show(
      notificationId: notificationId,
      title: notification.title,
      body: notification.body,
      kind: AppNotificationKind.booked,
      appointmentId: appointmentId,
    );
    await _scheduleReminders(
      doctorName: doctorName,
      appointmentId: appointmentId,
      appointmentStart: appointmentStart,
    );
  }

  @override
  Future<void> showCancellationSuccess({
    required String doctorName,
    required int notificationId,
    int? appointmentId,
  }) async {
    await _cancelReminders(appointmentId);
    final notification =
        CancellationSuccessNotificationEntity.fromDoctorName(doctorName);
    await _show(
      notificationId: notificationId,
      title: notification.title,
      body: notification.body,
      kind: AppNotificationKind.cancelled,
      appointmentId: appointmentId,
    );
  }

  @override
  Future<void> showRescheduleSuccess({
    required String doctorName,
    required int notificationId,
    int? appointmentId,
    DateTime? appointmentStart,
  }) async {
    await _cancelReminders(appointmentId);
    final notification =
        RescheduleSuccessNotificationEntity.fromDoctorName(doctorName);
    await _show(
      notificationId: notificationId,
      title: notification.title,
      body: notification.body,
      kind: AppNotificationKind.rescheduled,
      appointmentId: appointmentId,
    );
    await _scheduleReminders(
      doctorName: doctorName,
      appointmentId: appointmentId,
      appointmentStart: appointmentStart,
    );
  }

  Future<void> _show({
    required int notificationId,
    required String title,
    required String body,
    required AppNotificationKind kind,
    int? appointmentId,
  }) async {
    try {
      await LocalNotificationsService.showLocalNotification(
        id: notificationId,
        title: title,
        body: body,
      );
    } catch (e, stackTrace) {
      log(
        'Failed to show local notification',
        error: e,
        stackTrace: stackTrace,
        name: 'BookingNotificationRepoImpl',
      );
    }

    try {
      final supabaseAppointmentId =
          appointmentId ?? await _resolveSupabaseAppointmentId(notificationId);
      if (supabaseAppointmentId == null) {
        log(
          'Skipping local_notifications insert: missing appointments.id (api id=$notificationId)',
          name: 'BookingNotificationRepoImpl',
        );
        return;
      }
      await getIt<NotificationsRepo>().addNotification(
        kind: kind,
        appointmentId: supabaseAppointmentId,
      );
    } catch (e, stackTrace) {
      log(
        'Failed to insert local_notifications row',
        error: e,
        stackTrace: stackTrace,
        name: 'BookingNotificationRepoImpl',
      );
    }
  }

  Future<void> _scheduleReminders({
    required String doctorName,
    int? appointmentId,
    DateTime? appointmentStart,
  }) async {
    if (appointmentId == null || appointmentStart == null) return;
    final sessions = LoginSessionService.instance;
    final deadline = sessions.storage.deadline;

    final start =
        appointmentStart.isUtc ? appointmentStart.toLocal() : appointmentStart;
    final now = DateTime.now();
    if (!start.subtract(const Duration(minutes: 30)).isAfter(now)) return;

    for (final lead in AppointmentReminderLead.values) {
      final fireAt = start.subtract(lead.beforeAppointment);
      if (!fireAt.isAfter(now)) continue;

      try {
        await getIt<NotificationsRepo>().addNotification(
          kind: AppNotificationKind.reminder,
          appointmentId: appointmentId,
          createdAt: fireAt,
          reminderLeadMinutes: lead.beforeAppointment.inMinutes,
        );
      } catch (e, stackTrace) {
        log(
          'Failed to insert reminder local_notifications row',
          error: e,
          stackTrace: stackTrace,
          name: 'BookingNotificationRepoImpl',
        );
      }

      if (!sessions.canScheduleReminder(fireAt, deadline)) continue;
      final id = AppointmentReminderNotificationIds.forLead(
        appointmentId: appointmentId,
        lead: lead,
      );
      final copy = AppointmentReminderNotificationEntity.fromDoctorName(
        doctorName: doctorName,
        lead: lead,
      );
      try {
        await LocalNotificationsService.scheduleLocalNotification(
          id: id,
          title: copy.title,
          body: copy.body,
          scheduledAt: fireAt,
        );
        if (deadline != sessions.storage.deadline || !sessions.remembered) {
          await LocalNotificationsService.cancelLocalNotification(id);
        }
      } catch (e, stackTrace) {
        log(
          'Failed to schedule reminder (${lead.label})',
          error: e,
          stackTrace: stackTrace,
          name: 'BookingNotificationRepoImpl',
        );
      }
    }
  }

  Future<void> _cancelReminders(int? appointmentId) async {
    if (appointmentId == null) return;

    for (final id in AppointmentReminderNotificationIds.allFor(appointmentId)) {
      try {
        await LocalNotificationsService.cancelLocalNotification(id);
      } catch (e, stackTrace) {
        log(
          'Failed to cancel reminder notification $id',
          error: e,
          stackTrace: stackTrace,
          name: 'BookingNotificationRepoImpl',
        );
      }
    }

    try {
      await getIt<NotificationsRepo>().deleteNotifications(
        kind: AppNotificationKind.reminder,
        appointmentId: appointmentId,
      );
    } catch (e, stackTrace) {
      log(
        'Failed to delete reminder local_notifications row',
        error: e,
        stackTrace: stackTrace,
        name: 'BookingNotificationRepoImpl',
      );
    }
  }

  Future<int?> _resolveSupabaseAppointmentId(int apiAppointmentId) async {
    final row = await getIt<DatabaseService>().getAppointmentData(
      path: BackendEndpoint.addAppointmentData,
      appointID: apiAppointmentId.toString(),
    );
    if (row == null) return null;
    final rawId = row['id'];
    if (rawId is int) return rawId;
    return int.tryParse(rawId?.toString() ?? '');
  }
}
