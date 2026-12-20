import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/account_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  testWidgets(
    'authenticated Home action opens Account and switches back to Sign in after logout',
    (tester) async {
      await pumpAuthApp(
        tester,
        route: const HomeRoute(),
        afterInjection: () async {
          await AccountDesignFixture.install();
          await getIt<AuthCubit>().signIn(
            const SessionTokens(accessToken: 'audit-only-token'),
          );
        },
      );
      final action = find.byKey(const ValueKey('home-sign-in'));
      expect(
        find.descendant(of: action, matching: find.text('Account')),
        findsOneWidget,
      );
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('account-screen')), findsOneWidget);
      expect(
        getIt<AppRouter>().stack.any((route) => route.name == SignInRoute.name),
        isFalse,
      );
      await getIt<AuthCubit>().signOut();
      await tester.tap(find.byKey(const ValueKey('home-nav-home')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: action, matching: find.text('Sign in')),
        findsOneWidget,
      );
    },
  );
}
