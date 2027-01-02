import 'dart:async';
import 'package:dartz/dartz.dart' hide State;
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';
import 'package:one11_group/features/safety_box/domain/repositories/safety_box_repository.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/safety_box/presentation/widgets/safety_box_sheet.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/account_fixture.dart';
import 'helpers/auth_harness.dart';

class _PinRepository implements SafetyBoxRepository {
  _PinRepository(this.result);
  Future<Either<Failure, SafetyBoxPinStatus>> Function() result;
  int requests = 0;
  @override
  Future<Either<Failure, SafetyBoxPinStatus>> getPinStatus() {
    requests++;
    return result();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);

  Future<GlobalKey> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
  }) async {
    final key = await pumpAuthApp(
      tester,
      route: const HomeRoute(),
      language: language,
      theme: theme,
    );
    await tester.tap(find.byKey(const ValueKey('home-safety-box')));
    await tester.pumpAndSettle();
    return key;
  }

  Future<void> signedIn(
    WidgetTester tester, {
    _PinRepository? repository,
  }) async {
    await pumpAuthApp(
      tester,
      route: const HomeRoute(),
      afterInjection: () async {
        if (repository != null) {
          await getIt.unregister<SafetyBoxRepository>();
          getIt.registerSingleton<SafetyBoxRepository>(repository);
        }
        await getIt<AuthBloc>().signIn(
          const SessionTokens(accessToken: 'test-session'),
        );
      },
    );
    await tester.tap(find.byKey(const ValueKey('home-safety-box')));
  }

  testWidgets(
    'Home opens setup directly, then PIN entry without unlocking files',
    (tester) async {
      late AccountDesignFixture account;
      await pumpAuthApp(
        tester,
        route: const HomeRoute(),
        afterInjection: () async {
          account = await AccountDesignFixture.install(
            pinStatus: SafetyBoxPinStatus.notSet,
          );
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'test-session'),
          );
        },
      );
      await tester.tap(find.byKey(const ValueKey('home-safety-box')));
      await tester.pumpAndSettle();
      expect(find.byType(SafetyBoxSheet), findsNothing);
      expect(getIt<AppRouter>().current.name, SaveBoxRoute.name);
      expect(find.byKey(const ValueKey('save-box-pin')), findsNothing);
      for (final key in ['pin-new', 'pin-confirm']) {
        await tester.enterText(
          find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(EditableText),
          ),
          '0123',
        );
        await tester.pumpAndSettle();
      }
      final save = find.byKey(const ValueKey('pin-save'));
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(account.pinSaves, 1);
      expect(find.byKey(const ValueKey('save-box-pin')), findsOneWidget);
      expect(find.byKey(const ValueKey('save-box-upload')), findsNothing);
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        isEmpty,
      );
      await tester.tap(find.byKey(const ValueKey('details-back')));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, HomeRoute.name);
    },
  );

  testWidgets('a configured PIN opens verification directly with no sheet', (
    tester,
  ) async {
    final repository = _PinRepository(
      () async => const Right(SafetyBoxPinStatus.configured),
    );
    await signedIn(tester, repository: repository);
    await tester.pumpAndSettle();
    expect(repository.requests, 1);
    expect(find.byType(SafetyBoxSheet), findsNothing);
    expect(find.byKey(const ValueKey('pin-new')), findsNothing);
    expect(getIt<AppRouter>().current.name, SaveBoxRoute.name);
    expect(find.byKey(const ValueKey('save-box-pin')), findsOneWidget);
    expect(find.byKey(const ValueKey('save-box-upload')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('unknown PIN state remains an error and can be retried', (
    tester,
  ) async {
    final repository = _PinRepository(
      () async => const Left(ServerFailure(errorCode: ServerErrorCode.timeout)),
    );
    await signedIn(tester, repository: repository);
    await tester.pumpAndSettle();
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    expect(find.byKey(const ValueKey('pin-new')), findsNothing);
    repository.result = () async => const Right(SafetyBoxPinStatus.notSet);
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repository.requests, 2);
    expect(find.byKey(const ValueKey('pin-new')), findsOneWidget);
  });

  testWidgets('pending API binding never invents PIN status', (tester) async {
    await signedIn(tester);
    await tester.pumpAndSettle();
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    expect(find.byKey(const ValueKey('pin-new')), findsNothing);
  });

  testWidgets('closing a PIN check ignores its late response', (tester) async {
    final response = Completer<Either<Failure, SafetyBoxPinStatus>>();
    await signedIn(tester, repository: _PinRepository(() => response.future));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('details-back')));
    await tester.pumpAndSettle();
    response.complete(const Right(SafetyBoxPinStatus.notSet));
    await tester.pumpAndSettle();
    expect(find.byType(SafetyBoxSheet), findsNothing);
    expect(getIt<AppRouter>().current.name, HomeRoute.name);
    expect(tester.takeException(), isNull);
  });

  for (final size in [
    const Size(320, 568),
    const Size(393, 852),
    const Size(568, 320),
    const Size(768, 1024),
    const Size(280, 653),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0, 3.0]) {
          testWidgets(
            'Safety Box fits $size ${language.code} $theme text=$scale',
            (tester) async {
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
              final key = await open(tester, language: language, theme: theme);
              expect(find.byType(SafetyBoxSheet), findsOneWidget);
              expect(tester.takeException(), isNull);
              final sheet = tester.getRect(
                find
                    .descendant(
                      of: find.byType(BottomSheet),
                      matching: find.byType(Material),
                    )
                    .first,
              );
              expect(sheet.left, greaterThanOrEqualTo(0));
              expect(sheet.right, lessThanOrEqualTo(size.width));
              expect(sheet.width, lessThanOrEqualTo(600));
              expect(sheet.top, greaterThanOrEqualTo(24));
              expect(sheet.bottom, lessThanOrEqualTo(size.height));
              expect(
                Directionality.of(tester.element(find.byType(SafetyBoxSheet))),
                language == LanguageEnum.arabic
                    ? TextDirection.rtl
                    : TextDirection.ltr,
              );
              final create = find.byKey(
                const ValueKey('safety-box-create-account'),
              );
              await tester.ensureVisible(create);
              await tester.pumpAndSettle();
              expect(create.hitTestable(), findsOneWidget);
              final action = tester.getRect(create);
              expect(action.bottom, lessThanOrEqualTo(size.height - 24));
              expect(tester.takeException(), isNull);
              if (const bool.fromEnvironment('SAVE_SAFETY_PREVIEWS') &&
                  size == const Size(393, 852) &&
                  scale == 1) {
                await tester.runAsync(() async {
                  final boundary =
                      key.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary;
                  final image = await boundary.toImage();
                  final data = await image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  final file = File(
                    'tmp/safety-box-review/${language.code}-${theme.name}.png',
                  );
                  await file.parent.create(recursive: true);
                  await file.writeAsBytes(data!.buffer.asUint8List());
                  image.dispose();
                });
              }
            },
          );
        }
      }
    }
  }

  for (final entry in [
    ('safety-box-sign-in', SignInRoute.name),
    ('safety-box-create-account', CreateAccountRoute.name),
  ]) {
    testWidgets('${entry.$1} closes the sheet and opens authentication once', (
      tester,
    ) async {
      await open(tester);
      await tester.ensureVisible(find.byKey(ValueKey(entry.$1)));
      await tester.tap(find.byKey(ValueKey(entry.$1)));
      await tester.pumpAndSettle();
      expect(find.byType(SafetyBoxSheet), findsNothing);
      expect(getIt<AppRouter>().current.name, entry.$2);
      await getIt<AppRouter>().maybePopTop();
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, HomeRoute.name);
      expect(find.byType(SafetyBoxSheet), findsNothing);
    });
  }

  testWidgets(
    'dismissal preserves Home and repeated taps do not stack sheets',
    (tester) async {
      await pumpAuthApp(tester, route: const HomeRoute());
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scroll.position.jumpTo(20);
      await tester.pumpAndSettle();
      final safe = find.byKey(const ValueKey('home-safety-box'));
      final tapPosition = tester.getCenter(safe);
      await tester.tap(safe);
      // The first tap can already have put a modal barrier over the button.
      // Repeat the physical tap without targeting an obscured widget.
      await tester.tapAt(tapPosition);
      await tester.pumpAndSettle();
      expect(find.byType(SafetyBoxSheet), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('safety-box-close')));
      await tester.pumpAndSettle();
      expect(scroll.position.pixels, 20);
      expect(find.byType(SafetyBoxSheet), findsNothing);
      await tester.tap(safe);
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.byType(SafetyBoxSheet), findsNothing);
      await tester.tap(safe);
      await tester.pumpAndSettle();
      await getIt<AppRouter>().maybePopTop();
      await tester.pumpAndSettle();
      expect(find.byType(SafetyBoxSheet), findsNothing);
      expect(scroll.position.pixels, 20);
      expect(tester.takeException(), isNull);
    },
  );
}
