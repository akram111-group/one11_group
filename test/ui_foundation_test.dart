import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/features/settings/presentation/screens/settings_screen.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final size in [
    const Size(320, 568),
    const Size(393, 852),
    const Size(852, 393),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          'welcome and settings fit $size ${language.code} scale=$scale',
          (tester) async {
            SharedPreferences.setMockInitialValues({});
            FlutterSecureStorage.setMockInitialValues({});
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() async {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
              await resetInjection();
            });
            await configureInjection('dev');
            getIt<SettingsBloc>().add(SettingsLanguageChanged(language));
            await getIt<SettingsBloc>().stream.first;
            getIt<SettingsBloc>().add(SettingsThemeChanged(ThemeMode.dark));
            await getIt<SettingsBloc>().stream.first;
            await tester.pumpWidget(const App());
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            getIt<AppRouter>().push(const SettingsRoute());
            await tester.pumpAndSettle();
            expect(find.byType(SettingsScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets(
    'loading buttons prevent duplicate actions and keep their label',
    (tester) async {
      var pressed = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BaseElevatedButton.primary(
              label: 'Submit',
              loading: true,
              onPressed: () => pressed++,
            ),
          ),
        ),
      );
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
      expect(find.bySemanticsLabel('Submit'), findsOneWidget);
      expect(pressed, 0);
    },
  );
}
