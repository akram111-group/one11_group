import 'dart:math';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/data/utils/flavor_settings.dart';
import '../data/inbox_item.dart';
export '../data/inbox_item.dart' show PushDestination, NotificationTarget;
import 'push_controller.dart';

class PushAlert {
  const PushAlert(
    this.title,
    this.body,
    this.destination,
    this.id, {
    this.count,
  });
  final int? count;
  final String? title;
  final String? body;
  final PushDestination destination;
  final int id;

  static PushAlert? fromMessage(
    RemoteMessage message, {
    bool background = false,
  }) {
    // Android and APNs already display notification payloads outside the app.
    if (background && message.notification != null) return null;
    String? text(Object? value) =>
        value is String && value.trim().isNotEmpty ? value.trim() : null;
    final data = message.data;
    final title = text(message.notification?.title) ?? text(data['title']);
    final body = text(message.notification?.body) ?? text(data['body']);
    if (title == null && body == null) return null;
    final id = int.tryParse(data['notification_id']?.toString() ?? '');
    final destination = PushDestination.fromData(data);
    final count = destination == PushDestination.chat
        ? null
        : int.tryParse(data['unread_count']?.toString() ?? '');
    return PushAlert(
      title,
      body,
      destination,
      id != null && id > 0 && id <= 0x7fffffff
          ? id
          : (message.messageId?.hashCode ??
                    Random.secure().nextInt(0x7ffffffe)) &
                0x7fffffff,
      count: count != null && count >= 0 && count <= 0x7fffffff ? count : null,
    );
  }
}

class PushAlerts {
  PushAlerts({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();
  final FlutterLocalNotificationsPlugin _plugin;
  static const channel = AndroidNotificationChannel(
    'one11_alerts',
    '111 Group',
    importance: Importance.high,
  );
  static const icon = 'ic_one11_notification';

  Future<void> initialize(void Function(PushDestination) open) async {
    void onTap(NotificationResponse response) {
      final destination = PushDestination.decode(response.payload);
      if (destination != null) open(destination);
    }

    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(icon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: onTap,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp == true &&
        launch?.notificationResponse != null) {
      onTap(launch!.notificationResponse!);
    }
  }

  Future<void> show(PushAlert alert) => _plugin.show(
    id: alert.id,
    title: alert.title,
    body: alert.body,
    payload: alert.destination.payload,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        icon: icon,
        number: alert.count,
        largeIcon: const DrawableResourceAndroidBitmap('one11_logo'),
        color: const Color(0xffe9bc00),
        importance: Importance.high,
        priority: Priority.high,
        styleInformation: BigTextStyleInformation(alert.body ?? ''),
        visibility: NotificationVisibility.private,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBanner: true,
        presentList: true,
        presentSound: true,
      ),
    ),
  );
}

@pragma('vm:entry-point')
Future<void> handleDevBackgroundMessage(RemoteMessage message) async {
  if (!const bool.fromEnvironment('FIREBASE_ENABLED')) return;
  final alert = PushAlert.fromMessage(message, background: true);
  if (alert == null) return;
  final settings = getFlavorSettings();
  if (settings.flavorType != FlavorType.dev ||
      settings.firebaseOptions.projectId != 'group-bd58e') {
    return;
  }
  try {
    await Firebase.initializeApp(options: settings.firebaseOptions);
    final prefs = await SharedPreferences.getInstance();
    // Android may reuse a background isolate with an old preferences cache.
    await prefs.reload();
    if (!PushController.hasOptIn(prefs)) return;
    final permission =
        (await FirebaseMessaging.instance.getNotificationSettings())
            .authorizationStatus;
    if (permission != AuthorizationStatus.authorized &&
        permission != AuthorizationStatus.provisional) {
      return;
    }
    final alerts = PushAlerts();
    if (defaultTargetPlatform == TargetPlatform.android) {
      // The Android background isolate has no main-isolate tap callbacks.
      await alerts.initialize((_) {});
    }
    await alerts.show(alert);
  } on Exception {
    // Background execution may be interrupted. Never log message contents.
  }
}
