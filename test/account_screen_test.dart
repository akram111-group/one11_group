import 'dart:io';
import 'dart:async';
import 'package:dartz/dartz.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/features/account/presentation/screens/account_screen.dart';
import 'package:one11_group/features/account/presentation/widgets/account_content.dart';
import 'package:one11_group/features/account/presentation/widgets/account_settings_row.dart';
import 'package:one11_group/features/home/presentation/widgets/home_bottom_navigation.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/account_fixture.dart';
import '../integration_test/fixtures/logout_fixture.dart';
import 'package:one11_group/features/auth/domain/repositories/logout_repository.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: '111 Group',
      packageName: 'test',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    );
  });
  tearDown(resetInjection);

  Future<(GlobalKey, AccountDesignFixture?)> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    bool guest = false,
    AccountDesignFixture? fixture,
  }) async {
    AccountDesignFixture? repository;
    final key = await pumpAuthApp(
      tester,
      route: const HomeRoute(children: [AccountRoute()]),
      language: language,
      theme: theme,
      afterInjection: () async {
        await LogoutFixture.install();
        if (!guest) {
          repository = await AccountDesignFixture.install();
          if (fixture != null) {
            repository!.loadFailure = fixture.loadFailure;
            repository!.updateFailure = fixture.updateFailure;
          }
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'account-layout-test'),
          );
        }
      },
    );
    if (!guest) {
      await tester.runAsync(
        () => precacheImage(
          Assets.icons.png.account.avatar.provider(),
          tester.element(find.byType(AccountScreen)),
        ),
      );
      await tester.pumpAndSettle();
    }
    return (key, repository);
  }

  Future<void> reveal(WidgetTester tester, Finder target) async {
    await Scrollable.ensureVisible(tester.element(target), alignment: 0.3);
    await tester.pumpAndSettle();
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String name) async {
    if (!const bool.fromEnvironment('SAVE_ACCOUNT_PREVIEWS')) return;
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('tmp/account-review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final size in [
    const Size(280, 653),
    const Size(320, 568),
    const Size(393, 852),
    const Size(402, 874),
    const Size(568, 320),
    const Size(768, 1024),
    const Size(1366, 1024),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0, 3.0]) {
          testWidgets(
            'Account fits $size ${language.code} $theme text=$scale',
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
              final result = await open(
                tester,
                language: language,
                theme: theme,
              );
              expect(tester.takeException(), isNull);
              expect(find.text('Angel Test'), findsOneWidget);
              expect(find.textContaining('angel@example.com'), findsNothing);
              expect(find.textContaining('501234567'), findsNothing);
              expect(
                find.byKey(const ValueKey('account-row-personalDetails')),
                findsOneWidget,
              );
              expect(
                find.byKey(const ValueKey('account-row-emailMobile')),
                findsNothing,
              );
              final card = tester.getRect(
                find.byKey(const ValueKey('account-profile-card')),
              );
              expect(card.left, greaterThanOrEqualTo(0));
              expect(card.right, lessThanOrEqualTo(size.width));
              expect(card.width, lessThanOrEqualTo(552));
              final nav = tester.widget<HomeBottomNavigation>(
                find.byType(HomeBottomNavigation),
              );
              expect(nav.selected.name, 'account');
              if (size == const Size(393, 852) && scale == 1) {
                await capture(
                  tester,
                  result.$1,
                  '${language.code}-${theme.name}-top',
                );
              }
              final scroll = tester.state<ScrollableState>(
                find
                    .descendant(
                      of: find.byType(AccountContent),
                      matching: find.byType(Scrollable),
                    )
                    .first,
              );
              scroll.position.jumpTo(scroll.position.maxScrollExtent);
              await tester.pumpAndSettle();
              final footer = tester.getRect(
                find.byKey(const ValueKey('account-version')),
              );
              expect(
                footer.bottom,
                lessThanOrEqualTo(
                  tester.getRect(find.byType(HomeBottomNavigation)).top,
                ),
              );
              expect(tester.takeException(), isNull);
              if (size == const Size(393, 852) && scale == 1) {
                await capture(
                  tester,
                  result.$1,
                  '${language.code}-${theme.name}-bottom',
                );
              }
              expect(result.$2!.loads, 1);
            },
          );
        }
      }
    }
  }

  testWidgets(
    'guest profile never displays the Figma sample identity or verification',
    (tester) async {
      await open(tester, guest: true);
      expect(find.text('Angel Test'), findsNothing);
      expect(find.text('angel@example.com'), findsNothing);
      expect(find.text('Verified with UAE PASS'), findsNothing);
      await tester.tap(find.byKey(const ValueKey('account-profile-card')));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
    },
  );

  testWidgets('language and appearance persist and keep account scroll state', (
    tester,
  ) async {
    final result = await open(tester);
    final dark = find.byKey(const ValueKey('account-row-darkAppearance'));
    await reveal(tester, dark);
    await tester.tap(dark);
    await tester.pumpAndSettle();
    expect(getIt<SettingsBloc>().themeMode, ThemeMode.dark);
    final language = find.byKey(const ValueKey('account-row-language'));
    await reveal(tester, language);
    await tester.tap(language);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-language-ar')));
    await tester.pumpAndSettle();
    expect(getIt<SettingsBloc>().language, LanguageEnum.arabic);
    final scroll = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byType(AccountContent),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    final offset = scroll.position.pixels;
    await tester.tap(find.byKey(const ValueKey('home-nav-services')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-nav-account')));
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, offset);
    expect(result.$2!.loads, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'failed preference save preserves the value; successful save updates it',
    (tester) async {
      final result = await open(tester);
      result.$2!.updateFailure = const ServerFailure(
        errorCode: ServerErrorCode.timeout,
      );
      final row = find.byKey(
        const ValueKey('account-row-notificationPreference'),
      );
      await reveal(tester, row);
      AccountToggle toggle() => tester.widget<AccountToggle>(
        find.descendant(of: row, matching: find.byType(AccountToggle)),
      );
      expect(toggle().value, isTrue);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(toggle().value, isTrue);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Angel Test'), findsOneWidget);
      result.$2!.updateFailure = null;
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(toggle().value, isFalse);
      expect(result.$2!.saves, 2);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('initial profile error supports retry without fabricated data', (
    tester,
  ) async {
    final fixture = AccountDesignFixture()
      ..loadFailure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    final result = await open(tester, fixture: fixture);
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    expect(find.text('Angel Test'), findsNothing);
    result.$2!.loadFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Angel Test'), findsOneWidget);
    expect(result.$2!.loads, 2);
  });

  testWidgets('sign out requires confirmation and removes account data', (
    tester,
  ) async {
    await open(tester);
    final signOut = find.byKey(const ValueKey('account-row-signOut'));
    await reveal(tester, signOut);
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(getIt<AuthBloc>().state, AuthStatus.authenticated);
    expect((getIt<LogoutRepository>() as LogoutFixture).calls, 0);
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-confirm-sign-out')));
    await tester.pumpAndSettle();
    expect(getIt<AuthBloc>().state, AuthStatus.unauthenticated);
    expect(find.text('Angel Test'), findsNothing);
    expect((getIt<LogoutRepository>() as LogoutFixture).calls, 1);
    expect(await getIt<TokenStorage>().read(), isNull);
    expect(getIt<AppRouter>().current.name, SignInRoute.name);
    expect(tester.takeException(), isNull);
  });

  testWidgets('offline logout clears local session and opens Sign in', (
    tester,
  ) async {
    await open(tester);
    final fixture = getIt<LogoutRepository>() as LogoutFixture;
    fixture.failure = const ServerFailure(
      errorCode: ServerErrorCode.noInternetConnection,
    );
    final signOut = find.byKey(const ValueKey('account-row-signOut'));
    await reveal(tester, signOut);
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-confirm-sign-out')));
    await tester.pumpAndSettle();
    expect(fixture.calls, 1);
    expect(getIt<AuthBloc>().state, AuthStatus.unauthenticated);
    expect(await getIt<TokenStorage>().read(), isNull);
    expect(getIt<AppRouter>().current.name, SignInRoute.name);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pending logout disables its row and shows progress', (
    tester,
  ) async {
    await open(tester);
    final fixture = getIt<LogoutRepository>() as LogoutFixture;
    final pending = Completer<Either<Failure, Unit>>();
    fixture.pending = pending.future;
    final signOut = find.byKey(const ValueKey('account-row-signOut'));
    await reveal(tester, signOut);
    await tester.tap(signOut);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-confirm-sign-out')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.descendant(
        of: signOut,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    await tester.tap(signOut);
    await tester.pump();
    expect(fixture.calls, 1);
    pending.complete(const Right(unit));
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, SignInRoute.name);
  });
}
