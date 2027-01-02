import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/auth/data/repositories/password_recovery_repository_impl.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';
import '../test/password_recovery_test.dart' show Adapter;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final arabic in [false, true]) {
    testWidgets('Recovery native ${arabic ? 'Arabic dark' : 'English light'}', (
      tester,
    ) async {
      await startFixtureApp();
      final settings = getIt<SettingsBloc>();
      final language = settings.language;
      final theme = settings.themeMode;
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
      final adapter = Adapter();
      final repository = PasswordRecoveryRepositoryImpl(
        Dio(BaseOptions(baseUrl: 'https://api.test/api/'))
          ..httpClientAdapter = adapter,
      );
      final tokensBefore = await getIt<TokenStorage>().read();
      unawaited(
        getIt<AppRouter>().push(PasswordRecoveryRoute(repository: repository)),
      );
      await tester.pumpAndSettle();
      final suffix = arabic ? 'ar-dark' : 'en';
      Finder field(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(EditableText),
      );
      Future<void> enter(String key, String value) async {
        await tester.ensureVisible(field(key));
        await tester.pumpAndSettle();
        await tester.tap(field(key));
        await tester.pumpAndSettle();
        await tester.enterText(field(key), value);
        await tester.pumpAndSettle();
      }

      Future<void> submit() async {
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final button = find.byKey(const ValueKey('recovery-submit'));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await binding.takeScreenshot('recovery-request-ios-$suffix');
      await enter('recovery-email', 'recovery@example.com');
      expect(
        tester.widget<EditableText>(field('recovery-email')).textDirection,
        TextDirection.ltr,
      );
      await submit();
      await binding.takeScreenshot('recovery-code-ios-$suffix');
      await enter('recovery-code', arabic ? '٠١٢٣٤٥٦٧' : '01234567');
      expect(
        tester.widget<EditableText>(field('recovery-code')).controller.text,
        '012345',
      );
      await submit();
      expect(adapter.requests.last.data['otp'], '012345');
      expect(adapter.requests.last.data['type'], 'resetPassword');
      await binding.takeScreenshot('recovery-reset-ios-$suffix');
      await enter('recovery-password', 'Password123');
      await enter('recovery-confirmation', 'Password123');
      await submit();
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
      expect(await getIt<TokenStorage>().read(), tokensBefore);
      expect(tester.takeException(), isNull);
    });
  }
}
