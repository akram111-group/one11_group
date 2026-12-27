import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';
import 'fixtures/account_fixture.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/safety_box/presentation/widgets/safety_box_sheet.dart';
import 'package:one11_group/injection.dart';
import 'fixtures/fixture_app.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final platform = Platform.isAndroid ? 'android' : 'ios';
  testWidgets(
    'Safety Box native appearance, dismissal and authentication navigation',
    (tester) async {
      final fixture = await startFixtureApp();
      await AccountDesignFixture.install(pinStatus: SafetyBoxPinStatus.notSet);
      await tester.pumpAndSettle();
      final settings = getIt<SettingsBloc>();
      final language = settings.language;
      final theme = settings.themeMode;
      addTearDown(() async {
        settings.add(SettingsLanguageChanged(language));
        await settings.stream.first;
        settings.add(SettingsThemeChanged(theme));
        await settings.stream.first;
      });
      settings.add(SettingsLanguageChanged(LanguageEnum.english));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(ThemeMode.light));
      await settings.stream.first;
      final router = getIt<AppRouter>();
      unawaited(router.push(const HomeRoute()));
      await tester.pumpAndSettle();
      if (Platform.isAndroid) {
        await binding.convertFlutterSurfaceToImage();
        await tester.pumpAndSettle();
      }
      Future<void> open() async {
        await tester.tap(find.byKey(const ValueKey('home-safety-box')));
        await tester.pumpAndSettle();
        expect(find.byType(SafetyBoxSheet), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await open();
      expect(find.text('Your Safety Box'), findsOneWidget);
      await binding.takeScreenshot('safety-box-$platform-en');
      await tester.tap(find.byKey(const ValueKey('safety-box-close')));
      await tester.pumpAndSettle();
      expect(find.byType(SafetyBoxSheet), findsNothing);
      for (final entry in [
        ('safety-box-sign-in', SignInRoute.name),
        ('safety-box-create-account', CreateAccountRoute.name),
      ]) {
        await open();
        await tester.tap(find.byKey(ValueKey(entry.$1)));
        await tester.pumpAndSettle();
        expect(router.current.name, entry.$2);
        expect(find.byType(SafetyBoxSheet), findsNothing);
        await router.maybePopTop();
        await tester.pumpAndSettle();
        expect(router.current.name, HomeRoute.name);
      }
      expect(fixture.requests, 0);
      await fixture.signIn();
      await open();
      expect(
        find.byKey(const ValueKey('safety-box-pin-required')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('safety-box-sign-in')), findsNothing);
      await binding.takeScreenshot('safety-box-$platform-pin-required');
      await tester.tap(find.byKey(const ValueKey('safety-box-go-to-account')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account-screen')), findsOneWidget);
      await binding.takeScreenshot('safety-box-$platform-account');
      await tester.tap(find.byKey(const ValueKey('home-nav-home')));
      await tester.pumpAndSettle();
      fixture.failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
      await open();
      expect(find.byType(BaseErrorWidget), findsOneWidget);
      expect(
        find.byKey(const ValueKey('safety-box-pin-required')),
        findsNothing,
      );
      fixture.failure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('safety-box-pin-required')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('safety-box-close')));
      await tester.pumpAndSettle();
      fixture.status = SafetyBoxPinStatus.configured;
      await open();
      expect(
        find.byKey(const ValueKey('safety-box-pin-required')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('safety-box-go-to-account')),
        findsNothing,
      );
      await tester.tap(find.byKey(const ValueKey('safety-box-close')));
      await tester.pumpAndSettle();
      await getIt<AuthBloc>().signOut();
      settings.add(SettingsThemeChanged(ThemeMode.dark));
      await settings.stream.first;
      settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
      await settings.stream.first;
      await tester.pumpAndSettle();
      await open();
      expect(
        Directionality.of(tester.element(find.byType(SafetyBoxSheet))),
        TextDirection.rtl,
      );
      await binding.takeScreenshot('safety-box-$platform-ar-dark');
      await router.maybePopTop();
      await tester.pumpAndSettle();
      expect(find.byType(SafetyBoxSheet), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
