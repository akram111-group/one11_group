import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/auth/data/repositories/password_recovery_repository_impl.dart';
import 'package:one11_group/injection.dart';
import 'helpers/auth_harness.dart';
import 'password_recovery_test.dart' show Adapter;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(resetInjection);
  testWidgets(
    'forgot password verifies OTP, requires matching strong passwords, returns to Sign in',
    (tester) async {
      final adapter = Adapter();
      final repository = PasswordRecoveryRepositoryImpl(
        Dio(BaseOptions(baseUrl: 'https://api.test/api/'))
          ..httpClientAdapter = adapter,
      );
      await pumpAuthApp(
        tester,
        route: PasswordRecoveryRoute(repository: repository),
      );
      Finder field(String key) => find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(EditableText),
      );
      Future<void> enter(String key, String value) async {
        await tester.ensureVisible(field(key));
        await tester.enterText(field(key), value);
        await tester.pumpAndSettle();
      }

      Future<void> submit() async {
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        final target = find.byKey(const ValueKey('recovery-submit'));
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      ElevatedButton button() => tester.widget<ElevatedButton>(
        find.descendant(
          of: find.byKey(const ValueKey('recovery-submit')),
          matching: find.byType(ElevatedButton),
        ),
      );
      expect(button().onPressed, isNull);
      await enter('recovery-email', 'user@example.com');
      await submit();
      expect(find.byKey(const ValueKey('recovery-code')), findsOneWidget);
      expect(button().onPressed, isNull);
      await enter('recovery-code', '٠١٢٣٤٥');
      await submit();
      expect(await getIt<TokenStorage>().read(), isNull);
      await enter('recovery-password', 'Password123');
      await enter('recovery-confirmation', 'mismatch');
      expect(button().onPressed, isNull);
      await enter('recovery-confirmation', 'Password123');
      adapter.status = 422;
      adapter.responseBody = {
        'message': 'Check password',
        'errors': {
          'password': ['Check password'],
        },
      };
      await submit();
      expect(find.text('Check password'), findsWidgets);
      expect(getIt<AppRouter>().current.name, PasswordRecoveryRoute.name);
      expect(button().onPressed, isNull);
      adapter.status = 200;
      adapter.responseBody = null;
      await enter('recovery-password', 'Password1234');
      await enter('recovery-confirmation', 'Password1234');
      await submit();
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
      expect(await getIt<TokenStorage>().read(), isNull);
      expect(adapter.requests.length, 4);
      expect(tester.takeException(), isNull);
    },
  );
}
