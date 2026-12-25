import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/appointments_backend_fixture.dart';
import '../integration_test/fixtures/appointments_flow.dart';
import '../integration_test/fixtures/home_reference_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  setUpAll(loadAuthFonts);
  tearDown(resetInjection);
  for (final arabic in [false, true]) {
    testWidgets(
      'Calendar and List open authenticated details, handle missing data, retry and logout (Arabic $arabic)',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        FlutterSecureStorage.setMockInitialValues({});
        late HomeReferenceFixture session;
        final api = AppointmentsBackendFixture();
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = arabic
            ? const Size(320, 568)
            : const Size(393, 852);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await pumpAuthApp(
          tester,
          route: const HomeRoute(),
          theme: arabic ? ThemeMode.dark : ThemeMode.light,
          language: arabic ? LanguageEnum.arabic : LanguageEnum.english,
          afterInjection: () async {
            session = await HomeReferenceFixture.install();
            addTearDown(session.close);
            await api.install(session);
          },
        );
        await exerciseAppointments(tester, session, api, arabic: arabic);
      },
    );
  }
}
