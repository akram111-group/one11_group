import 'package:flutter/material.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/support/domain/entities/support_ticket.dart';
import 'package:one11_group/features/support/domain/repositories/support_repository.dart';
import 'fixtures/fixture_app.dart';
import 'fixtures/account_fixture.dart';
import 'fixtures/support_backend_fixture.dart';

/// Interactive generated-client preview; no real enquiry or email is sent.
Future<void> main() async {
  final session = await startFixtureApp();
  await session.signIn();
  await AccountDesignFixture.install();
  await SupportBackendFixture.install();
  getIt<SettingsBloc>().add(SettingsLanguageChanged(LanguageEnum.english));
  await getIt<SettingsBloc>().stream.first;
  getIt<SettingsBloc>().add(SettingsThemeChanged(ThemeMode.light));
  await getIt<SettingsBloc>().stream.first;
  await getIt<SupportRepository>().createTicket(
    const SupportTicketInput(
      topic: SupportTopic.technicalIssue,
      message: 'Please help me upload my document.',
    ),
  );
  await WidgetsBinding.instance.endOfFrame;
  await getIt<AppRouter>().replaceAll([const HomeRoute(), SupportRoute()]);
}
