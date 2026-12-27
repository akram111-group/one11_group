import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/theme/app_theme.dart';
import 'package:one11_group/features/welcome/presentation/screens/welcome_screen.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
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
      final settings = getIt<SettingsBloc>();
      expect(settings.language, LanguageEnum.english);
      expect(settings.themeMode, ThemeMode.light);
      expect(
        Theme.of(
          tester.element(find.byType(WelcomeScreen)),
        ).textTheme.bodyMedium?.fontFamily,
        'Poppins',
      );
      final lightTheme = Theme.of(tester.element(find.byType(WelcomeScreen)));
      expect(lightTheme.colorScheme.surface, const Color(0xFFFFFFFF));
      expect(lightTheme.colors.muted, const Color(0xFF4B4D55));

      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      await tester.pumpAndSettle();
      var context = tester.element(find.byType(WelcomeScreen));
      expect(find.text('وطنك الثاني\nيبدأ من هنا.'), findsOneWidget);
      expect(Directionality.of(context), TextDirection.rtl);
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(Theme.of(context).colorScheme.surface, const Color(0xFF2C2C2A));
      expect(Theme.of(context).colors.muted, const Color(0xFFB4B3AC));
      expect(Theme.of(context).textTheme.bodyMedium?.fontFamily, 'Nunito');

      await tester.pumpWidget(const SizedBox.shrink());
      // Let Bloc stream subscriptions finish closing outside the fake clock.
      await tester.runAsync(resetInjection);
      await configureInjection('dev');
      expect(getIt<SettingsBloc>().language, LanguageEnum.arabic);
      expect(getIt<SettingsBloc>().themeMode, ThemeMode.dark);
      await tester.pumpWidget(const App());
      await tester.pumpAndSettle();
      expect(find.text('وطنك الثاني\nيبدأ من هنا.'), findsOneWidget);

      getIt<SettingsBloc>().add(SettingsLanguageChanged(LanguageEnum.english));
      await getIt<SettingsBloc>().stream.first;
      getIt<SettingsBloc>().add(SettingsThemeChanged(ThemeMode.light));
      await getIt<SettingsBloc>().stream.first;
      await tester.pumpAndSettle();
      context = tester.element(find.byType(WelcomeScreen));
      expect(Directionality.of(context), TextDirection.ltr);
      expect(Theme.of(context).brightness, Brightness.light);
      expect(find.text('Your second home\nstarts here.'), findsOneWidget);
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
      expect(getIt<SettingsBloc>().language, LanguageEnum.english);
      expect(getIt<SettingsBloc>().themeMode, ThemeMode.light);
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
      getIt<SettingsBloc>().add(SettingsLanguageChanged(LanguageEnum.arabic));
      await getIt<SettingsBloc>().stream.first;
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
    getIt<AppRouter>().push(const SettingsRoute());
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    await tester.tap(find.byType(BaseReactiveDropDown<LanguageEnum>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية').last);
    await tester.pumpAndSettle();
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(getIt<SettingsBloc>().language, LanguageEnum.arabic);
    await tester.tap(find.byType(BaseReactiveDropDown<ThemeMode>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داكن').last);
    await tester.pumpAndSettle();
    expect(getIt<SettingsBloc>().themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(SettingsScreen))).brightness,
      Brightness.dark,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('وطنك الثاني\nيبدأ من هنا.'), findsOneWidget);
  });
}
