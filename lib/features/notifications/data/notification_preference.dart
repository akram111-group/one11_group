import 'package:shared_preferences/shared_preferences.dart';

/// The user's preference is independent of OS permission and token ownership.
extension NotificationPreference on SharedPreferences {
  bool notificationsWanted(int userId) =>
      getBool('one11.notifications.enabled.$userId') ?? true;

  Future<bool> saveNotificationsWanted(int userId, bool value) =>
      setBool('one11.notifications.enabled.$userId', value);
}
