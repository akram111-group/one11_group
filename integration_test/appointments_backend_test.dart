import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/appointments_backend_fixture.dart';
import 'fixtures/appointments_flow.dart';
import 'fixtures/home_reference_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  tearDown(resetInjection);
  for (final arabic in [false, true]) {
    testWidgets(
      'Calendar and appointment details ${arabic ? "AR dark" : "EN light"}',
      (tester) async {
        await configureInjection('dev');
        final session = await HomeReferenceFixture.install();
        addTearDown(session.close);
        final api = AppointmentsBackendFixture();
        await api.install(session);
        final settings = getIt<SettingsBloc>();
        final language = settings.language, theme = settings.themeMode;
        addTearDown(() async {
          settings.add(SettingsLanguageChanged(language));
          await settings.stream.first;
          settings.add(SettingsThemeChanged(theme));
          await settings.stream.first;
        });
        settings.add(
          SettingsLanguageChanged(
            arabic ? LanguageEnum.arabic : LanguageEnum.english,
          ),
        );
        await settings.stream.first;
        settings.add(
          SettingsThemeChanged(arabic ? ThemeMode.dark : ThemeMode.light),
        );
        await settings.stream.first;
        runApp(const App());
        await tester.pumpAndSettle();
        await getIt<AppRouter>().replaceAll([const HomeRoute()]);
        await tester.pumpAndSettle();
        await exerciseAppointments(tester, session, api, arabic: arabic);
      },
    );
  }
}
