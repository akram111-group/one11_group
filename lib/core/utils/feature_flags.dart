import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class FeatureFlags {
  FirebaseRemoteConfig? _config;

  /// Call only after Firebase initialization. Defaults must be safe offline values.
  Future<void> initialize(Map<String, dynamic> defaults) async {
    if (Firebase.apps.isEmpty) throw StateError('Firebase must be initialized');
    final config = FirebaseRemoteConfig.instance;
    await config.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 1),
      ),
    );
    await config.setDefaults(defaults);
    _config = config;
  }

  Future<bool> refresh() async {
    final config = _config;
    if (config == null) return false;
    try {
      return await config.fetchAndActivate();
    } on FirebaseException {
      return false;
    }
  }

  bool enabled(String key, {bool fallback = false}) =>
      _config?.getAll().containsKey(key) == true
      ? _config!.getBool(key)
      : fallback;
  String text(String key, {String fallback = ''}) =>
      _config?.getAll().containsKey(key) == true
      ? _config!.getString(key)
      : fallback;
}
