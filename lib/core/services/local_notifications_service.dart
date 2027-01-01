import 'dart:developer';

import 'package:docdoc/features/bookAppoint/domain/entities/appointment_reminder_notification_entity.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

class LocalNotificationsService {
  static FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static final ValueNotifier<bool> pendingAppointmentNavigation =
      ValueNotifier(false);

  static void onTap(NotificationResponse _) {
    openAppointmentsFromNotification();
  }

  static void openAppointmentsFromNotification() {
    pendingAppointmentNavigation.value = true;
  }

  static const androidChannelId = 'docdoc_chime';
  static const androidChannelName = 'DocDoc notifications';
  static const androidSoundName =
      'elevenlabs_positive_chime_for_accepted_user_input';
  static bool _timeZonesReady = false;

  static Future<void> init() async {
    await _ensureTimeZones();
    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: onTap,
    );
    final launchDetails =
        await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
    final launchResponse = launchDetails?.notificationResponse;
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchResponse != null) {
      onTap(launchResponse);
    }

    const channel = AndroidNotificationChannel(
      androidChannelId,
      androidChannelName,
      description: 'Notifications with custom chime',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(androidSoundName),
      audioAttributesUsage: AudioAttributesUsage.notification,
    );
    final androidPlugin =
        flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(channel);
    await androidPlugin?.requestNotificationsPermission();
    await androidPlugin?.requestExactAlarmsPermission();
  }

  static Future<void> _ensureTimeZones() async {
    if (_timeZonesReady) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    _timeZonesReady = true;
  }

  static NotificationDetails _notificationDetails(String? body) {
    final android = AndroidNotificationDetails(
      androidChannelId,
      androidChannelName,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound(androidSoundName),
      audioAttributesUsage: AudioAttributesUsage.notification,
      styleInformation: body == null ? null : BigTextStyleInformation(body),
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    return NotificationDetails(android: android, iOS: ios);
  }

  static Future<void> showBasicNotification(RemoteMessage message) async {
    /* Uint8List? imageBytes;
    final imageUrl = message.notification?.android?.imageUrl;

    if (imageUrl != null && Uri.tryParse(imageUrl)?.hasScheme == true) {
      try {
        final image = await http.get(Uri.parse(imageUrl));
        if (image.statusCode == 200 && image.bodyBytes.isNotEmpty) {
          imageBytes = image.bodyBytes;
        }
      } catch (_) {
        // Show the notification without an image if the download fails.
      }
    }*/

    await showLocalNotification(
      id: 0,
      title: message.notification?.title,
      body: message.notification?.body,
      // imageBytes: imageBytes,
    );
  }

  static Future<void> showLocalNotification({
    required int id,
    required String? title,
    required String? body,
    //Uint8List? imageBytes,
  }) async {
    /*  StyleInformation? styleInformation;
    ByteArrayAndroidBitmap? bitmap;
    if (imageBytes != null && imageBytes.isNotEmpty) {
      bitmap = ByteArrayAndroidBitmap.fromBase64String(
        base64Encode(imageBytes),
      );
      styleInformation = BigPictureStyleInformation(
        bitmap,
        largeIcon: bitmap,
        contentTitle: title,
        summaryText: body,
      );
    }*/

    await flutterLocalNotificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _notificationDetails(body),
    );
  }

  static Future<void> scheduleLocalNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    String? payload,
  }) async {
    await _ensureTimeZones();
    final when = scheduledAt.isUtc ? scheduledAt.toLocal() : scheduledAt;
    if (!when.isAfter(DateTime.now())) return;

    final tzDate = tz.TZDateTime.from(when, tz.local);
    try {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: _notificationDetails(body),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        payload: payload,
      );
    } catch (_) {
      await flutterLocalNotificationsPlugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: tzDate,
        notificationDetails: _notificationDetails(body),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: payload,
      );
    }
  }

  static Future<void> cancelLocalNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id: id);
  }

  static Future<void> cancelAppointmentReminders() async {
    try {
      final pending =
          await flutterLocalNotificationsPlugin.pendingNotificationRequests();
      await Future.wait([
        for (final request in pending)
          if (AppointmentReminderNotificationIds.isReminder(request.id))
            cancelLocalNotification(request.id),
      ]);
    } catch (_) {
      log('Could not clear scheduled appointment reminders',
          name: 'LocalNotificationsService');
    }
  }
}
