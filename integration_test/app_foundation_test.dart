import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:local_auth/local_auth.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/data/utils/flavor_settings.dart';
import 'package:one11_group/core/presentation/widgets/dropdowns/base_reactive_drop_down.dart';
import 'package:one11_group/features/welcome/presentation/screens/welcome_screen.dart';
import 'package:one11_group/features/settings/presentation/screens/settings_screen.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/main.dart' as application;
import 'package:one11_group/src/app.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('normal startup, settings persistence, and native services', (
    tester,
  ) async {
    final testErrorHandler = FlutterError.onError;
    final testPlatformErrorHandler = PlatformDispatcher.instance.onError;
    await application.main();
    // Keep the test binding's error collection after production startup installs
    // its Crashlytics handler. Otherwise widget failures could be hidden.
    FlutterError.onError = testErrorHandler;
    PlatformDispatcher.instance.onError = testPlatformErrorHandler;
    await tester.pumpAndSettle();

    final settings = getIt<SettingsBloc>();
    final originalLanguage = settings.language;
    final originalTheme = settings.themeMode;
    const storage = FlutterSecureStorage();
    final storageKey =
        'one11_foundation_check_${DateTime.now().microsecondsSinceEpoch}';
    addTearDown(() async {
      await storage.delete(key: storageKey);
      getIt<SettingsBloc>().add(SettingsLanguageChanged(originalLanguage));
      await getIt<SettingsBloc>().stream.first;
      getIt<SettingsBloc>().add(SettingsThemeChanged(originalTheme));
      await getIt<SettingsBloc>().stream.first;
      await resetInjection();
    });

    const expectedFlavor = String.fromEnvironment('EXPECTED_FLAVOR');
    if (expectedFlavor.isNotEmpty) expect(appFlavor, expectedFlavor);
    expect(
      Firebase.app().options.appId,
      getFlavorSettings().firebaseOptions.appId,
    );
    expect(
      Firebase.app().options.projectId,
      appFlavor == 'dev' ? 'group-bd58e' : 'divine-tempo-442206-d6',
    );
    final info = await PackageInfo.fromPlatform();
    final suffix = switch (appFlavor) {
      'dev' => '.dev',
      'stg' => '.stg',
      _ => '',
    };
    expect(info.packageName, 'com.mutanttech.one11group$suffix');

    settings.add(SettingsLanguageChanged(LanguageEnum.english));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.light));
    await settings.stream.first;
    await tester.pumpAndSettle();
    expect(find.text('Your second home\nstarts here.'), findsOneWidget);
    getIt<AppRouter>().push(const SettingsRoute());
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.byType(BaseReactiveDropDown<LanguageEnum>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BaseReactiveDropDown<ThemeMode>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داكن').last);
    await tester.pumpAndSettle();
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(settings.language, LanguageEnum.arabic);
    expect(settings.themeMode, ThemeMode.dark);

    // Reconstruct dependencies and the root app using real platform storage.
    await tester.pumpWidget(const SizedBox.shrink());
    await resetInjection();
    await configureInjection(getFlavorSettings().environment);
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(getIt<SettingsBloc>().language, LanguageEnum.arabic);
    expect(getIt<SettingsBloc>().themeMode, ThemeMode.dark);
    final context = tester.element(find.byType(WelcomeScreen));
    expect(Directionality.of(context), TextDirection.rtl);
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(find.text('وطنك الثاني\nيبدأ من هنا.'), findsOneWidget);

    await storage.write(key: storageKey, value: 'foundation-round-trip');
    expect(await storage.read(key: storageKey), 'foundation-round-trip');
    await storage.delete(key: storageKey);
    expect(await storage.read(key: storageKey), isNull);
    final localAuth = LocalAuthentication();
    final supported = await localAuth.isDeviceSupported();
    final biometrics = await localAuth.getAvailableBiometrics();
    final notificationSettings = await FirebaseMessaging.instance
        .getNotificationSettings();
    final crashlytics = FirebaseCrashlytics.instance;
    if (const bool.fromEnvironment('SEND_CRASHLYTICS_TEST')) {
      // Explicitly opt in and restrict intentional reports to the dev app.
      expect(appFlavor, 'dev');
      expect(crashlytics.isCrashlyticsCollectionEnabled, isTrue);
      await crashlytics.recordError(
        StateError('ONE11_FOUNDATION_NONFATAL_20261208'),
        StackTrace.current,
        reason: 'Intentional pre-feature foundation test',
        fatal: false,
        printDetails: false,
      );
      await crashlytics.sendUnsentReports();
      debugPrint('CRASHLYTICS_CHECK intentional nonfatal recorded for dev');
    }
    debugPrint(
      'FOUNDATION_RESULT flavor=$appFlavor '
      'package=${info.packageName} firebase=initialized '
      'secureStorage=passed settingsPersistence=passed '
      'biometricSupported=$supported biometricTypes=${biometrics.length} '
      'crashlyticsCollection=${crashlytics.isCrashlyticsCollectionEnabled} '
      'notifications=${notificationSettings.authorizationStatus.name}',
    );
    expect(tester.takeException(), isNull);
  });
}
