import 'dart:developer';

import 'package:docdoc/core/api_services/doctor_module.dart';
import 'package:docdoc/core/helper_models/doctor_model.dart';
import 'package:docdoc/core/services/database_service.dart';
import 'package:docdoc/core/utils/backend_endpoint.dart';
import 'package:docdoc/features/notifications/domain/entities/app_notification_entity.dart';
import 'package:docdoc/features/notifications/domain/repos/notifications_repo.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class NotificationsRepoImpl extends ChangeNotifier implements NotificationsRepo {
  NotificationsRepoImpl({required this.databaseService});

  final DatabaseService databaseService;
  final DoctorModule _doctorModule = DoctorModule();

  List<AppNotificationEntity> _items = [];

  @override
  List<AppNotificationEntity> get items => List.unmodifiable(_items);

  @override
  int get unreadCount => _items.where((e) => !e.isRead).length;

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

  @override
  Future<void> fetchNotifications() async {
    final userId = _currentUserId;
    if (userId == null) {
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

        final doctors = await _doctorModule.getAllDoctorsWithMergedRatings();
        final doctorById = <int, DoctorModel>{
          for (final doctor in doctors) doctor.id: doctor,
        };

        _items = rows
            .map((row) {
              final appointmentId = _parseInt(row['appointment_id']);
              final appointment =
                  appointmentId == null ? null : appointmentById[appointmentId];
              final doctorId = _parseInt(appointment?['api_doctor_id']);
              final doctorName =
                  doctorId == null ? '' : (doctorById[doctorId]?.name ?? '');
              return AppNotificationEntity.fromSupabaseRow(
                row,
                doctorName: doctorName,
              );
            })
            .where(_isVisibleInApp)
            .toList();
      } catch (_) {
        _items = rows
            .map(
              (row) => AppNotificationEntity.fromSupabaseRow(
                row,
                doctorName: '',
              ),
            )
            .where(_isVisibleInApp)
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
      notifyListeners();
    }
  }

  @override
  Future<void> addNotification({
    required AppNotificationKind kind,
    required int appointmentId,
    DateTime? createdAt,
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
    await databaseService.addLocalNotification(
      path: BackendEndpoint.localNotifications,
      data: data,
    );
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
  }

  @override
  Future<void> markAllAsRead() async {
    final userId = _currentUserId;
    if (userId == null) return;
    if (_items.every((e) => e.isRead)) return;

    await databaseService.markAllLocalNotificationsReadForUser(
      path: BackendEndpoint.localNotifications,
      userId: userId,
    );
    await fetchNotifications();
  }
}
