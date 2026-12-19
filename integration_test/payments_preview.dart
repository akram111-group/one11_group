import 'package:flutter/material.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_fixture.dart';

Future<void> main() async {
  final fixture = await startFixtureApp();
  await AccountDesignFixture.install();
  await fixture.signIn();
  await getIt<AppSettings>().setLanguage(LanguageEnum.english);
  await getIt<AppSettings>().setThemeMode(ThemeMode.light);
  await WidgetsBinding.instance.endOfFrame;
  getIt<AppRouter>().replaceAll([
    HomeRoute(
      children: [
        AccountRoute(children: [const AccountOverviewRoute(), PaymentsRoute()]),
      ],
    ),
  ]);
}
