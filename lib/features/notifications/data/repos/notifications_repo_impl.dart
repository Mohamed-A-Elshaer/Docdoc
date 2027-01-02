import 'dart:async';
import 'dart:developer';

import 'package:docdoc/core/api_services/doctor_module.dart';
import 'package:docdoc/core/helper_functions/parse_appointment_start_time.dart';
import 'package:docdoc/core/services/login_session_service.dart';
import 'package:docdoc/features/bookAppoint/domain/entities/appointment_reminder_notification_entity.dart';
import 'package:docdoc/core/helper_models/doctor_model.dart';
import 'package:docdoc/core/services/database_service.dart';
import 'package:docdoc/core/utils/backend_endpoint.dart';
import 'package:docdoc/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:docdoc/features/notifications/domain/repos/notifications_repo.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationsRepoImpl extends ChangeNotifier
    implements NotificationsRepo {
  NotificationsRepoImpl({required this.databaseService});

  final DatabaseService databaseService;
  final DoctorModule _doctorModule = DoctorModule();

  List<AppNotificationEntity> _items = [];
  Timer? _visibilityTimer;
  int _fetchGeneration = 0;
  String? _loadedUserId;
  int? _restoredSession;

  @override
  List<AppNotificationEntity> get items =>
      List.unmodifiable(_items.where(_isVisibleInApp));

  @override
  int get unreadCount => items.where((e) => !e.isRead).length;

  String? get _currentUserId {
    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null || uid.trim().isEmpty) return null;
    return uid;
  }

  int? _parseInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  bool _isVisibleInApp(AppNotificationEntity item) {
    if (item.kind != AppNotificationKind.reminder) return true;
    return !item.createdAt.isAfter(DateTime.now());
  }

  void _scheduleNextReminderRefresh() {
    _visibilityTimer?.cancel();
    final now = DateTime.now();
    final futureReminders = _items
        .where((item) =>
            item.kind == AppNotificationKind.reminder &&
            item.createdAt.isAfter(now))
        .map((item) => item.createdAt)
        .toList()
      ..sort();
    if (futureReminders.isEmpty) return;
    _visibilityTimer = Timer(futureReminders.first.difference(now), () {
      notifyListeners();
      _scheduleNextReminderRefresh();
    });
  }

  @override
  void dispose() {
    _visibilityTimer?.cancel();
    super.dispose();
  }

  @override
  Future<void> fetchNotifications() async {
    final generation = ++_fetchGeneration;
    final session = LoginSessionService.instance.activeSession;
    final userId = _currentUserId;
    if (_loadedUserId != userId) {
      _loadedUserId = userId;
      _items = [];
      _visibilityTimer?.cancel();
    }
    if (userId == null) {
      _visibilityTimer?.cancel();
      _items = [];
      notifyListeners();
      return;
    }

    notifyListeners();

    try {
      final rows = await databaseService.getLocalNotificationsForUser(
        path: BackendEndpoint.localNotifications,
        userId: userId,
      );
      try {
        final appointments = await databaseService.getAppointmentsForUser(
          path: BackendEndpoint.addAppointmentData,
          userUid: userId,
        );

        final appointmentById = <int, Map<String, dynamic>>{};
        for (final row in appointments) {
          final id = _parseInt(row['id']);
          if (id != null) {
            appointmentById[id] = row;
          }
        }

        final doctors = await _doctorModule.getAllDoctors();
        if (generation != _fetchGeneration || userId != _currentUserId) return;
        final doctorById = <int, DoctorModel>{
          for (final doctor in doctors) doctor.id: doctor,
        };

        _items = rows.map((row) {
          final appointmentId = _parseInt(row['appointment_id']);
          final appointment =
              appointmentId == null ? null : appointmentById[appointmentId];
          final doctorId = _parseInt(appointment?['doctors_id']);
          final doctorName =
              doctorId == null ? '' : (doctorById[doctorId]?.name ?? '');
          return AppNotificationEntity.fromSupabaseRow(
            row,
            doctorName: doctorName,
          );
        }).toList();
        if (session != null && session != _restoredSession) {
          unawaited(_restoreReminders(session, generation, appointmentById));
        }
      } catch (_) {
        if (generation != _fetchGeneration || userId != _currentUserId) return;
        _items = rows
            .map(
              (row) => AppNotificationEntity.fromSupabaseRow(
                row,
                doctorName: '',
              ),
            )
            .toList();
      }
    } catch (e, stackTrace) {
      log(
        'Failed to fetch local_notifications',
        error: e,
        stackTrace: stackTrace,
        name: 'NotificationsRepoImpl',
      );
    } finally {
      _scheduleNextReminderRefresh();
      notifyListeners();
    }
  }

  // Home fetches notifications on every login and resume. Use the unfiltered
  // rows because future reminders are intentionally hidden from the inbox.
  Future<void> _restoreReminders(int session, int generation,
      Map<int, Map<String, dynamic>> appointments) async {
    final sessions = LoginSessionService.instance;
    final scheduled = <int>{};
    var failed = false;
    for (final item in _items) {
      if (generation != _fetchGeneration || session != sessions.activeSession) {
        return;
      }
      if (item.kind != AppNotificationKind.reminder) continue;
      final appointment = appointments[item.appointmentId];
      final lead = AppointmentReminderLead.forSavedReminder(
        minutes: item.reminderLeadMinutes,
        fireAt: item.createdAt,
        appointmentStart: parseAppointmentStartTime(appointment?['start_time']),
        status: appointment?['status']?.toString(),
        now: DateTime.now(),
      );
      if (lead == null) continue;
      final id = AppointmentReminderNotificationIds.forLead(
        appointmentId: item.appointmentId,
        lead: lead,
      );
      if (!scheduled.add(id)) continue;
      final copy = AppointmentReminderNotificationEntity.fromDoctorName(
        doctorName: item.doctorName,
        lead: lead,
      );
      try {
        await sessions.scheduleReminder(
          session: session,
          id: id,
          fireAt: item.createdAt,
          title: item.listTitle,
          body: copy.body,
        );
      } catch (error) {
        failed = true;
        log('Failed to restore an appointment reminder', error: error);
      }
    }
    if (!failed &&
        generation == _fetchGeneration &&
        session == sessions.activeSession) {
      _restoredSession = session;
    }
  }

  @override
  Future<void> addNotification({
    required AppNotificationKind kind,
    required int appointmentId,
    DateTime? createdAt,
    int? reminderLeadMinutes,
  }) async {
    final userId = _currentUserId;
    if (userId == null) {
      log(
        'Skipping local_notifications insert: no signed-in user',
        name: 'NotificationsRepoImpl',
      );
      return;
    }

    final data = <String, dynamic>{
      'user_id': userId,
      'type': kind.typeValue,
      'is_read': false,
      'appointment_id': appointmentId,
    };
    if (createdAt != null) {
      data['created_at'] = createdAt.toUtc().toIso8601String();
    }
    if (kind == AppNotificationKind.reminder && reminderLeadMinutes != null) {
      data['reminder_lead_minutes'] = reminderLeadMinutes;
    }
    await databaseService.addLocalNotification(
      path: BackendEndpoint.localNotifications,
      data: data,
    );
    await fetchNotifications();
  }

  @override
  Future<void> deleteNotifications({
    required AppNotificationKind kind,
    required int appointmentId,
  }) async {
    await databaseService.deleteLocalNotificationsByAppointmentAndType(
      path: BackendEndpoint.localNotifications,
      appointmentId: appointmentId,
      type: kind.typeValue,
    );
    await fetchNotifications();
  }

  @override
  Future<void> markAllAsRead() async {
    final userId = _currentUserId;
    if (userId == null) return;
    if (items.every((e) => e.isRead)) return;

    await databaseService.markAllLocalNotificationsReadForUser(
      path: BackendEndpoint.localNotifications,
      userId: userId,
    );
    await fetchNotifications();
  }
}
