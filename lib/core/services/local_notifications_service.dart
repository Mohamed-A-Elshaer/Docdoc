import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

class LocalNotificationsService {
  static FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  static StreamController<NotificationResponse> streamController =
      StreamController();
  static onTap(NotificationResponse notificationResponse) {
    streamController.add(notificationResponse);
  }

  static const androidChannelId = 'docdoc_chime';
  static const androidChannelName = 'DocDoc notifications';
  static const androidSoundName =
      'elevenlabs_positive_chime_for_accepted_user_input';

  static Future<void> init() async {
    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await flutterLocalNotificationsPlugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: onTap,
      onDidReceiveBackgroundNotificationResponse: onTap,
    );

    const channel = AndroidNotificationChannel(
      androidChannelId,
      androidChannelName,
      description: 'Notifications with custom chime',
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(androidSoundName),
      audioAttributesUsage: AudioAttributesUsage.notification,
    );
    final androidPlugin = flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(channel);
    await androidPlugin?.requestNotificationsPermission();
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

    final android = AndroidNotificationDetails(
      androidChannelId,
      androidChannelName,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      //styleInformation: styleInformation,
      //largeIcon: bitmap,
      sound: const RawResourceAndroidNotificationSound(androidSoundName),
      audioAttributesUsage: AudioAttributesUsage.notification,
    );
    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );
    await flutterLocalNotificationsPlugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(android: android, iOS: ios),
    );
  }
}
