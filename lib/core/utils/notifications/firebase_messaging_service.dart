import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';

/// No permission prompt or backend token registration happens on construction.
@lazySingleton
class FirebaseMessagingService {
  FirebaseMessaging get _messaging {
    if (Firebase.apps.isEmpty) {
      throw StateError(
        'Enable and initialize Firebase before using push messaging',
      );
    }
    return FirebaseMessaging.instance;
  }

  // Foreground messages use our local notification, including on iOS.
  Future<void> useLocalForegroundAlerts() =>
      _messaging.setForegroundNotificationPresentationOptions(
        alert: false,
        badge: false,
        sound: false,
      );

  Future<NotificationSettings> settings() =>
      _messaging.getNotificationSettings();
  Future<NotificationSettings> requestPermission() =>
      _messaging.requestPermission();
  Future<String?> token({String? webVapidKey}) =>
      _messaging.getToken(vapidKey: webVapidKey);
  Future<String?> apnsToken() => _messaging.getAPNSToken();
  Future<void> deleteToken() => _messaging.deleteToken();
  Future<RemoteMessage?> initialMessage() => _messaging.getInitialMessage();
  Stream<String> get tokenRefresh => _messaging.onTokenRefresh;
  Stream<RemoteMessage> get foregroundMessages {
    _messaging;
    return FirebaseMessaging.onMessage;
  }

  Stream<RemoteMessage> get openedMessages {
    _messaging;
    return FirebaseMessaging.onMessageOpenedApp;
  }
}
