import 'dart:async';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/account/domain/repositories/account_deletion_repository.dart';
import 'package:one11_group/features/account/presentation/widgets/delete_account_dialog.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/account_fixture.dart';
import '../integration_test/fixtures/account_deletion_fixture.dart';
import 'helpers/auth_harness.dart';

class _Pending extends AccountDeletionFixture {
  final result = Completer<Either<Failure, Unit>>();
  @override
  Future<Either<Failure, Unit>> deleteOwnAccount() {
    calls++;
    return result.future;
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
  Future<AccountDeletionFixture> open(
    WidgetTester tester, {
    AccountDeletionFixture? fixture,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
  }) async {
    final repo = fixture ?? AccountDeletionFixture();
    await pumpAuthApp(
      tester,
      route: const HomeRoute(children: [AccountRoute()]),
      language: language,
      theme: theme,
      afterInjection: () async {
        await AccountDesignFixture.install();
        await getIt.unregister<AccountDeletionRepository>();
        getIt.registerSingleton<AccountDeletionRepository>(repo);
        await getIt<AuthBloc>().signIn(
          const SessionTokens(accessToken: 'deletion-flow-fixture'),
        );
      },
    );
    await tester.ensureVisible(find.byKey(const ValueKey('account-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('account-delete')));
    await tester.pumpAndSettle();
    return repo;
  }

  Future<void> consent(WidgetTester tester) async {
    final box = find.byKey(const ValueKey('account-delete-consent'));
    await tester.ensureVisible(box);
    await tester.pumpAndSettle();
    await tester.tap(box);
    await tester.pumpAndSettle();
  }

  testWidgets('delete is disabled until consent; cancelling never calls API', (
    tester,
  ) async {
    final repo = await open(tester);
    expect(
      find.text('Are you sure you want to delete this account?'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.byKey(const ValueKey('account-confirm-delete')),
          )
          .onPressed,
      isNull,
    );
    await consent(tester);
    await tester.tap(find.byKey(const ValueKey('account-delete-cancel')));
    await tester.pumpAndSettle();
    expect(repo.calls, 0);
    expect(getIt<AuthBloc>().state, AuthStatus.authenticated);
  });
  testWidgets(
    'confirmed success clears token and removes private navigation history',
    (tester) async {
      final repo = await open(tester);
      await consent(tester);
      await tester.tap(find.byKey(const ValueKey('account-confirm-delete')));
      await tester.pumpAndSettle();
      expect(repo.calls, 1);
      expect(await getIt<TokenStorage>().read(), isNull);
      expect(getIt<AuthBloc>().state, AuthStatus.unauthenticated);
      expect(getIt<AppRouter>().stack.map((r) => r.name), [SignInRoute.name]);
      expect(find.byType(DeleteAccountDialog), findsNothing);
    },
  );
  testWidgets('server failure preserves login and is correctable', (
    tester,
  ) async {
    final repo = AccountDeletionFixture()
      ..failure = const ServerFailure(errorCode: ServerErrorCode.forbidden);
    await open(tester, fixture: repo);
    await consent(tester);
    await tester.tap(find.byKey(const ValueKey('account-confirm-delete')));
    await tester.pumpAndSettle();
    expect(repo.calls, 1);
    expect(getIt<AuthBloc>().state, AuthStatus.authenticated);
    expect(find.byType(DeleteAccountDialog), findsOneWidget);
    repo.failure = null;
    await tester.tap(find.byKey(const ValueKey('account-confirm-delete')));
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(getIt<AuthBloc>().state, AuthStatus.unauthenticated);
  });
  testWidgets('pending deletion blocks duplicate taps, cancel and Back', (
    tester,
  ) async {
    final repo = _Pending();
    await open(tester, fixture: repo);
    await consent(tester);
    await tester.tap(find.byKey(const ValueKey('account-confirm-delete')));
    await tester.pump();
    expect(
      tester
          .widget<TextButton>(
            find.byKey(const ValueKey('account-delete-cancel')),
          )
          .onPressed,
      isNull,
    );
    await tester.tap(find.byKey(const ValueKey('account-confirm-delete')));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(repo.calls, 1);
    expect(find.byType(DeleteAccountDialog), findsOneWidget);
    repo.result.complete(const Right(unit));
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, SignInRoute.name);
  });
  for (final size in [const Size(280, 653), const Size(568, 320)]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'deletion confirmation fits $size $language $theme at large text',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            tester.view.viewPadding = const FakeViewPadding(
              top: 24,
              bottom: 24,
            );
            tester.platformDispatcher.textScaleFactorTestValue = 3;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.view.resetPadding();
              tester.view.resetViewPadding();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            final repo = await open(tester, language: language, theme: theme);
            await consent(tester);
            final button = find.byKey(const ValueKey('account-confirm-delete'));
            await tester.ensureVisible(button);
            await tester.pumpAndSettle();
            expect(button.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
            expect(repo.calls, 0);
          },
        );
      }
    }
  }
}
