import 'dart:async';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/features/account/domain/entities/safety_box_pin.dart';
import 'package:one11_group/features/account/domain/repositories/account_repository.dart';
import 'package:one11_group/features/account/presentation/screens/safety_box_pin_screen.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/account_fixture.dart';
import 'helpers/auth_harness.dart';

class _DelayedPin extends AccountDesignFixture {
  final response = Completer<Either<Failure, SafetyBoxPinStatus>>();
  @override
  Future<Either<Failure, SafetyBoxPinStatus>> saveSafetyBoxPin(
    SafetyBoxPin pin,
  ) {
    pinSaves++;
    return response.future;
  }
}

class _UnconfirmedPin extends AccountDesignFixture {
  @override
  Future<Either<Failure, SafetyBoxPinStatus>> saveSafetyBoxPin(
    SafetyBoxPin pin,
  ) async => const Right(SafetyBoxPinStatus.notSet);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<AccountDesignFixture> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    bool guest = false,
    AccountDesignFixture? fixture,
  }) async {
    final repository = fixture ?? AccountDesignFixture();
    await pumpAuthApp(
      tester,
      route: const SafetyBoxPinRoute(),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<AccountRepository>();
        getIt.registerSingleton<AccountRepository>(repository);
        if (!guest) {
          await getIt<AuthCubit>().signIn(
            const SessionTokens(accessToken: 'pin-test'),
          );
        }
      },
    );
    return repository;
  }

  Finder field(String name) => find.descendant(
    of: find.byKey(ValueKey(name)),
    matching: find.byType(EditableText),
  );
  Future<void> revealSave(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('pin-save'));
    if (save.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        save,
        250,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('account-editor-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await Scrollable.ensureVisible(tester.element(save), alignment: 0.3);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, String first, String second) async {
    await tester.enterText(field('pin-new'), first);
    await tester.enterText(field('pin-confirm'), second);
    await tester.pumpAndSettle();
  }

  for (final size in [
    const Size(280, 653),
    const Size(320, 568),
    const Size(393, 852),
    const Size(568, 320),
    const Size(768, 1024),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0, 3.0]) {
          testWidgets('PIN fits $size $language $theme text=$scale', (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.viewPadding = const FakeViewPadding(
              top: 24,
              bottom: 24,
            );
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.view.resetViewPadding();
              tester.view.resetPadding();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            await open(tester, language: language, theme: theme);
            expect(find.byType(SafetyBoxPinScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
            await enter(tester, '5826', '');
            expect(
              tester.widget<EditableText>(field('pin-new')).obscureText,
              isTrue,
            );
            await revealSave(tester);
            final button = find.byKey(const ValueKey('pin-save'));
            expect(button.hitTestable(), findsOneWidget);
            expect(
              tester.getRect(button).bottom,
              lessThanOrEqualTo(size.height - 24),
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets('empty, incomplete and mismatched PINs never reach repository', (
    tester,
  ) async {
    final repo = await open(tester);
    await revealSave(tester);
    await tester.tap(find.byKey(const ValueKey('pin-save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a 4-digit PIN.'), findsNWidgets(2));
    await enter(tester, '5826', '5827');
    await revealSave(tester);
    await tester.tap(find.byKey(const ValueKey('pin-save')));
    await tester.pumpAndSettle();
    expect(find.text('The PINs do not match.'), findsOneWidget);
    expect(repo.pinSaves, 0);
  });
  testWidgets('Arabic and Persian PIN digits normalize before validation', (
    tester,
  ) async {
    final repo = await open(tester, language: LanguageEnum.arabic);
    await enter(tester, '٥٨٢٦', '۵۸۲۶');
    expect(
      tester.widget<EditableText>(field('pin-new')).controller.text,
      '5826',
    );
    expect(
      tester.widget<EditableText>(field('pin-confirm')).controller.text,
      '5826',
    );
    await revealSave(tester);
    await tester.tap(find.byKey(const ValueKey('pin-save')));
    await tester.pumpAndSettle();
    expect(repo.pinSaves, 1);
  });

  testWidgets('numeric paste is limited to four digits and moves focus', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(field('pin-new'), '5a8269');
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(field('pin-new')).controller.text,
      '5826',
    );
    expect(
      tester.widget<EditableText>(field('pin-confirm')).focusNode.hasFocus,
      isTrue,
    );
    await tester.enterText(field('pin-confirm'), '58');
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(field('pin-confirm')).controller.text,
      '58',
    );
  });
  testWidgets('save failure preserves values and retry succeeds', (
    tester,
  ) async {
    final repo = await open(tester);
    repo.pinFailure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await enter(tester, '5826', '5826');
    await revealSave(tester);
    await tester.tap(find.byKey(const ValueKey('pin-save')));
    await tester.pumpAndSettle();
    expect(repo.pinSaves, 1);
    expect(
      tester.widget<EditableText>(field('pin-new')).controller.text,
      '5826',
    );
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    repo.pinFailure = null;
    await revealSave(tester);
    await tester.tap(find.byKey(const ValueKey('pin-save')));
    await tester.pumpAndSettle();
    expect(repo.pinSaves, 2);
    expect(find.byType(SafetyBoxPinScreen), findsNothing);
  });
  testWidgets('duplicate saves blocked and late result after Back is ignored', (
    tester,
  ) async {
    final repo = _DelayedPin();
    await open(tester, fixture: repo);
    await enter(tester, '5826', '5826');
    await revealSave(tester);
    final save = tester
        .widget<BaseElevatedButton>(find.byKey(const ValueKey('pin-save')))
        .onPressed!;
    save();
    save();
    await tester.pump();
    expect(repo.pinSaves, 1);
    await getIt<AppRouter>().maybePopTop();
    await tester.pumpAndSettle();
    repo.response.complete(const Right(SafetyBoxPinStatus.configured));
    await tester.pumpAndSettle();
    expect(find.byType(SafetyBoxPinScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('guest cannot open the protected editor', (tester) async {
    final repo = await open(tester, guest: true);
    expect(find.byType(SafetyBoxPinScreen), findsNothing);
    expect(repo.pinSaves, 0);
  });
  testWidgets('unconfirmed server state cannot report successful setup', (
    tester,
  ) async {
    await open(tester, fixture: _UnconfirmedPin());
    await enter(tester, '5826', '5826');
    await revealSave(tester);
    await tester.tap(find.byKey(const ValueKey('pin-save')));
    await tester.pumpAndSettle();
    expect(find.byType(SafetyBoxPinScreen), findsOneWidget);
    expect(find.byType(SnackBar), findsOneWidget);
  });
  testWidgets('short screen with keyboard keeps Save reachable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.view.resetViewInsets();
    });
    await open(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.tap(field('pin-new'));
    await tester.pumpAndSettle();
    await revealSave(tester);
    final save = find.byKey(const ValueKey('pin-save'));
    expect(save.hitTestable(), findsOneWidget);
    expect(tester.getRect(save).bottom, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });
  testWidgets('sign out removes the private PIN editor', (tester) async {
    await open(tester);
    await enter(tester, '5826', '58');
    await getIt<AuthCubit>().signOut();
    await tester.pumpAndSettle();
    expect(find.byType(SafetyBoxPinScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
  test(
    'PIN validates four ASCII digits without leaking them in diagnostics',
    () {
      expect(SafetyBoxPin('5826').toString(), 'SafetyBoxPin(redacted)');
      for (final value in ['123', '12345', 'abcd', '١٢٣٤']) {
        expect(() => SafetyBoxPin(value), throwsArgumentError);
      }
    },
  );
}
