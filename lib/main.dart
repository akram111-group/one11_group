import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/data/utils/flavor_settings.dart';
import 'core/presentation/blocs/auth/auth_bloc.dart';
import 'core/presentation/blocs/bloc_storage.dart';
import 'core/presentation/widgets/image_loading.dart';
import 'core/utils/font_licenses.dart';
import 'features/home/presentation/blocs/home/home_bloc.dart';
import 'features/home/presentation/quick_access_startup.dart';
import 'features/news/presentation/blocs/news_list/news_list_bloc.dart';
import 'features/news/presentation/news_cover.dart';
import 'features/news/presentation/news_startup.dart';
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
  ImageLoading.initialize();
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
  await initializeBlocStorage();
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
  final app = RepositoryProvider<QuickAccessStartup>(
    lazy: false,
    create: (_) => QuickAccessStartup(
      getIt<AuthBloc>(),
      () => getIt<HomeBloc>(),
      prefetchAllowed: ImageLoading.prefetchAllowed,
    ),
    dispose: (startup) => startup.dispose(),
    child: Builder(
      builder: (context) => RepositoryProvider<NewsStartup>(
        lazy: false,
        create: (_) => NewsStartup(
          () => getIt<NewsListBloc>(),
          prefetchAllowed: ImageLoading.prefetchAllowed,
          loadImage: (url) => NewsCover.preload(context, url),
          onCoverActivity: ImageLoading.setBackgroundCoverActive,
        )..prepare(),
        dispose: (startup) => startup.dispose(),
        child: const App(),
      ),
    ),
  );
  return enableDevPush
      ? PushHost(
          platform: defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
          child: app,
        )
      : app;
}
