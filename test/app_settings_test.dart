import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/features/home/presentation/screens/home_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'package:one11_group/core/presentation/widgets/dropdowns/base_reactive_drop_down.dart';
import 'package:one11_group/features/settings/presentation/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);

  testWidgets(
    'language and theme update the app and survive injection restart',
    (tester) async {
      await configureInjection('dev');
      await tester.pumpWidget(const App());
      await tester.pumpAndSettle();
      final settings = getIt<AppSettings>();
      expect(settings.language, LanguageEnum.english);
      expect(settings.themeMode, ThemeMode.light);

      await settings.setLanguage(LanguageEnum.arabic);
      await settings.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      var context = tester.element(find.byType(HomeScreen));
      expect(find.text('مرحباً بكم في ون إليفن جروب'), findsOneWidget);
      expect(Directionality.of(context), TextDirection.rtl);
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(Theme.of(context).textTheme.bodyMedium?.fontFamily, 'Nunito');

      await tester.pumpWidget(const SizedBox.shrink());
      await resetInjection();
      await configureInjection('dev');
      expect(getIt<AppSettings>().language, LanguageEnum.arabic);
      expect(getIt<AppSettings>().themeMode, ThemeMode.dark);
      await tester.pumpWidget(const App());
      await tester.pumpAndSettle();
      expect(find.text('مرحباً بكم في ون إليفن جروب'), findsOneWidget);

      await getIt<AppSettings>().setLanguage(LanguageEnum.english);
      await getIt<AppSettings>().setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();
      context = tester.element(find.byType(HomeScreen));
      expect(Directionality.of(context), TextDirection.ltr);
      expect(Theme.of(context).brightness, Brightness.light);
      expect(find.text('Welcome to One11 Group'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'invalid saved preferences fall back to the reference defaults',
    () async {
      SharedPreferences.setMockInitialValues({
        'app_language': 'invalid',
        'app_theme_mode': 'invalid',
      });
      await configureInjection('dev');
      expect(getIt<AppSettings>().language, LanguageEnum.english);
      expect(getIt<AppSettings>().themeMode, ThemeMode.light);
    },
  );

  test(
    'existing Dio instance uses the current language on every request',
    () async {
      await configureInjection('dev');
      final dio = getIt<Dio>();
      final languages = <String>[];
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            languages.add(options.headers['Accept-Language'] as String);
            handler.resolve(
              Response<void>(requestOptions: options, statusCode: 200),
            );
          },
        ),
      );
      await dio.get<void>('/language-test');
      await getIt<AppSettings>().setLanguage(LanguageEnum.arabic);
      await dio.get<void>('/language-test');
      expect(languages, ['EN', 'AR']);
    },
  );
  testWidgets('settings screen changes language and appearance through UI', (
    tester,
  ) async {
    await configureInjection('dev');
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.byType(BaseReactiveDropDown<LanguageEnum>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية').last);
    await tester.pumpAndSettle();
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(getIt<AppSettings>().language, LanguageEnum.arabic);
    await tester.tap(find.byType(BaseReactiveDropDown<ThemeMode>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داكن').last);
    await tester.pumpAndSettle();
    expect(getIt<AppSettings>().themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
      Brightness.dark,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('مرحباً بكم في ون إليفن جروب'), findsOneWidget);
  });
}
