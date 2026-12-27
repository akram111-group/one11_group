import 'package:flutter/material.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_fixture.dart';

Future<void> main() async {
  final fixture = await startFixtureApp();
  await AccountDesignFixture.install();
  await fixture.signIn();
  getIt<SettingsBloc>().add(SettingsLanguageChanged(LanguageEnum.english));
  await getIt<SettingsBloc>().stream.first;
  getIt<SettingsBloc>().add(SettingsThemeChanged(ThemeMode.light));
  await getIt<SettingsBloc>().stream.first;
  await WidgetsBinding.instance.endOfFrame;
  getIt<AppRouter>().replaceAll([
    HomeRoute(
      children: [
        AccountRoute(children: [const AccountOverviewRoute(), PaymentsRoute()]),
      ],
    ),
  ]);
}
