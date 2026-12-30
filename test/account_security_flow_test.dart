import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/account/domain/entities/pin_reset_token.dart';
import 'package:one11_group/features/account/presentation/screens/account_security_screen.dart';
import 'package:one11_group/features/account/presentation/screens/safety_box_pin_screen.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/account_security_fixture.dart';
import '../integration_test/fixtures/account_fixture.dart';
import '../integration_test/fixtures/sign_in_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(resetInjection);
  late GlobalKey preview;
  final resetToken = List.filled(60, 'A').join();
  Future<AccountSecurityFixture> open(
    WidgetTester tester,
    AccountSecurityAction action, {
    bool guest = false,
    PinResetToken? token,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
  }) async {
    late AccountSecurityFixture fixture;
    preview = await pumpAuthApp(
      tester,
      route: AccountSecurityRoute(action: action, initialToken: token),
      language: language,
      theme: theme,
      afterInjection: () async {
        fixture = await AccountSecurityFixture.install();
        await AccountDesignFixture.install();
        if (!guest) {
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'security-ui-fixture'),
          );
        }
      },
    );
    return fixture;
  }

  Finder field(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(EditableText),
  );
  Future<void> enter(WidgetTester tester, String key, String text) async {
    await tester.ensureVisible(field(key));
    await tester.enterText(field(key), text);
    await tester.pumpAndSettle();
  }

  ElevatedButton button(WidgetTester tester) => tester.widget<ElevatedButton>(
    find.descendant(
      of: find.byKey(const ValueKey('security-submit')),
      matching: find.byType(ElevatedButton),
    ),
  );
  Future<void> reveal(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final target = find.byKey(const ValueKey('security-submit'));
    if (target.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        target,
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('account-editor-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
  }

  Future<bool> enabled(WidgetTester tester) async {
    await reveal(tester);
    return button(tester).onPressed != null;
  }

  Future<void> submit(WidgetTester tester) async {
    await reveal(tester);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final target = find.byKey(const ValueKey('security-submit'));
    await tester.ensureVisible(target);
    ScaffoldMessenger.of(tester.element(target)).hideCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('password editor shows labels and submits from one footer', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await open(tester, AccountSecurityAction.password);
    expect(find.text('Update your password'), findsOneWidget);
    expect(find.text('Update'), findsOneWidget);
    await enter(tester, 'security-old-password', 'OldPass123');
    await enter(tester, 'security-new-password', 'NewPass123');
    await tester.tap(field('security-confirm-password'));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('The values must match.'), findsNothing);
    expect(find.text('The passwords do not match.'), findsNothing);
    if (const bool.fromEnvironment('SAVE_DETAILS_PREVIEWS')) {
      await tester.runAsync(() async {
        final boundary =
            preview.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('tmp/personal-details-review/password.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
  });
  testWidgets(
    'password change validates, keeps wrong-current-password retryable and submits own credentials',
    (tester) async {
      final fixture = await open(tester, AccountSecurityAction.password);
      expect(await enabled(tester), isFalse);
      await enter(tester, 'security-old-password', 'OldPass123');
      await enter(tester, 'security-new-password', 'weak');
      await enter(tester, 'security-confirm-password', 'weak');
      expect(await enabled(tester), isFalse);
      await enter(tester, 'security-new-password', 'NewPass123');
      await enter(tester, 'security-confirm-password', 'Mismatch123');
      expect(await enabled(tester), isFalse);
      await enter(tester, 'security-confirm-password', 'NewPass123');
      fixture.failure = const ServerFailure(
        errorCode: ServerErrorCode.invalidData,
        statusCode: 400,
        message: 'Current password does not match.',
      );
      await submit(tester);
      expect(getIt<AppRouter>().current.name, AccountSecurityRoute.name);
      expect(find.text('Current password does not match.'), findsWidgets);
      expect(await enabled(tester), isFalse);
      fixture.failure = null;
      await enter(tester, 'security-old-password', 'CorrectPass123');
      await submit(tester);
      expect(fixture.passwordCalls, 2);
      expect(fixture.password!.current, 'CorrectPass123');
      expect(fixture.password!.password, 'NewPass123');
      expect(find.byType(AccountSecurityScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'PIN change requires current PIN and matching confirmation, normalizes Arabic digits',
    (tester) async {
      final fixture = await open(tester, AccountSecurityAction.changePin);
      expect(await enabled(tester), isFalse);
      await enter(tester, 'new_pin', '٠٠٤٢');
      await enter(tester, 'confirm_pin', '٠٠٤٢');
      expect(await enabled(tester), isFalse);
      await enter(tester, 'old_pin', '٠١٢٣');
      fixture.failure = const ServerFailure(
        errorCode: ServerErrorCode.invalidData,
        statusCode: 400,
        message: 'Current PIN does not match.',
      );
      await submit(tester);
      expect(find.text('Current PIN does not match.'), findsWidgets);
      fixture.failure = null;
      await enter(tester, 'old_pin', '٠٠١٢');
      await submit(tester);
      expect(fixture.pinCalls, 2);
      expect(fixture.oldPin, '0012');
      expect(fixture.newPin, '0042');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'reset never submits on open or invalid link; success offers new PIN creation',
    (tester) async {
      final fixture = await open(tester, AccountSecurityAction.confirmPinReset);
      expect(fixture.resetCalls, 0);
      expect(await enabled(tester), isFalse);
      await enter(
        tester,
        'security-reset-link',
        'https://other.test/portal/profile?token=$resetToken',
      );
      expect(await enabled(tester), isFalse);
      await enter(
        tester,
        'security-reset-link',
        'https://app111.mutant.ae/portal/profile?token=$resetToken',
      );
      expect(fixture.resetCalls, 0);
      await submit(tester);
      expect(fixture.resetCalls, 1);
      expect(fixture.resetToken, resetToken);
      expect(find.byKey(const ValueKey('security-reset-link')), findsNothing);
      await submit(tester);
      expect(find.byType(SafetyBoxPinScreen), findsOneWidget);
      await enter(tester, 'pin-new', '0042');
      await enter(tester, 'pin-confirm', '0042');
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final save = find.byKey(const ValueKey('pin-save'));
      if (save.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          save,
          200,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('account-editor-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
      }
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account-screen')), findsOneWidget);
      expect(find.byType(AccountSecurityScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('reset link survives sign in and is not executed automatically', (
    tester,
  ) async {
    final fixture = await open(
      tester,
      AccountSecurityAction.confirmPinReset,
      guest: true,
      token: PinResetToken(resetToken),
    );
    final login = await SignInFixture.install();
    login.outcome = const SignInAuthenticated(
      SessionTokens(accessToken: 'link-login-fixture'),
    );
    expect(find.byKey(const ValueKey('security-reset-link')), findsNothing);
    await submit(tester);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('sign-in-toggle-mode')),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('sign-in-toggle-mode')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('sign-in-toggle-mode')));
    await tester.pumpAndSettle();
    await enter(tester, 'sign-in-email', 'client@example.com');
    await enter(tester, 'sign-in-password', 'Password123');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final target = find.byKey(const ValueKey('sign-in-submit'));
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, AccountSecurityRoute.name);
    expect(
      tester.widget<EditableText>(field('security-reset-link')).controller.text,
      resetToken,
    );
    expect(fixture.resetCalls, 0);
    expect(tester.takeException(), isNull);
  });
  for (final action in AccountSecurityAction.values) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('$action fits small screen $language $theme', (
          tester,
        ) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(280, 653);
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(() {
            tester.view.resetDevicePixelRatio();
            tester.view.resetPhysicalSize();
            tester.platformDispatcher.clearTextScaleFactorTestValue();
          });
          await open(tester, action, language: language, theme: theme);
          expect(find.byType(AccountSecurityScreen), findsOneWidget);
          expect(tester.takeException(), isNull);
          final target = find.byKey(const ValueKey('security-submit'));
          await reveal(tester);
          await tester.pumpAndSettle();
          expect(target.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
