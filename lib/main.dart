import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/data/utils/flavor_settings.dart';
import 'core/utils/font_licenses.dart';
import 'features/notifications/presentation/push_alerts.dart';
import 'features/notifications/presentation/push_host.dart';
import 'injection.dart';
import 'src/app.dart';
import 'src/dev_launch_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
  registerFontLicenses();
  final settings = getFlavorSettings();
  final ready = _initializeApp(settings);
  if (!kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      settings.flavorType == FlavorType.dev) {
    runApp(DevLaunchScreen(ready: ready));
    await ready;
  } else {
    runApp(await ready);
  }
}

Future<Widget> _initializeApp(FlavorSettings settings) async {
  const firebaseEnabled = bool.fromEnvironment('FIREBASE_ENABLED');
  if (firebaseEnabled) {
    await Firebase.initializeApp(options: settings.firebaseOptions);
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }
  }
  await configureInjection(settings.environment);
  final enableDevPush =
      firebaseEnabled &&
      settings.flavorType == FlavorType.dev &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS) &&
      Firebase.app().options.projectId == 'group-bd58e';
  if (enableDevPush) {
    FirebaseMessaging.onBackgroundMessage(handleDevBackgroundMessage);
  }
  return enableDevPush
      ? PushHost(
          platform: defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
          child: const App(),
        )
      : const App();
}
