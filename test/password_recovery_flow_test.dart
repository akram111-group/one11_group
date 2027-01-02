import 'package:dio/dio.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/utils/launcher_utils.dart';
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

class _PrivacyLauncher extends LauncherUtils {
  Uri? lastUri;
  @override
  Future<bool> openWebsite(Uri uri) async {
    lastUri = uri;
    return true;
  }
}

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
      expect(find.byKey(const ValueKey('recovery-phone')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('recovery-mode')));
      await tester.pumpAndSettle();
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
  testWidgets('Privacy opens the verified site from sign-in and registration', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final launcher = _PrivacyLauncher();
    await pumpAuthApp(
      tester,
      route: SignInRoute(),
      afterInjection: () async {
        await getIt.unregister<LauncherUtils>();
        getIt.registerSingleton<LauncherUtils>(launcher);
      },
    );
    for (final registration in [false, true]) {
      if (registration) {
        getIt<AppRouter>().push(CreateAccountRoute());
        await tester.pumpAndSettle();
      }
      await tester.drag(
        find.byType(CustomScrollView).last,
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      final link = find
          .textContaining('Privacy Policy', findRichText: true)
          .last;
      await tester.ensureVisible(link);
      await tester.pumpAndSettle();
      await tester.tapOnText(find.textRange.ofSubstring('Privacy Policy'));
      await tester.pumpAndSettle();
      expect(
        launcher.lastUri.toString(),
        'https://app.111group.ae/privacy-policy',
      );
      launcher.lastUri = null;
    }
  });

  for (final language in LanguageEnum.values) {
    testWidgets('mobile recovery, resend, Back and Sign in in $language', (
      tester,
    ) async {
      final small = language.isArabic;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = small
          ? const Size(320, 568)
          : const Size(393, 852);
      tester.platformDispatcher.textScaleFactorTestValue = small ? 1.6 : 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      final adapter = Adapter();
      final repository = PasswordRecoveryRepositoryImpl(
        Dio(BaseOptions(baseUrl: 'https://api.test/api/'))
          ..httpClientAdapter = adapter,
      );
      await pumpAuthApp(tester, route: SignInRoute(), language: language);
      final router = getIt<AppRouter>();
      router.push(PasswordRecoveryRoute(repository: repository));
      await tester.pumpAndSettle();
      Finder byName(String name) => find.byKey(ValueKey('recovery-$name'));
      Finder editable(String name) => find.descendant(
        of: byName(name),
        matching: find.byType(EditableText),
      );
      Future<void> tap(Finder target) async {
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      Future<void> type(String key, String text) async {
        await tester.ensureVisible(editable(key));
        await tester.enterText(editable(key), text);
        await tester.pumpAndSettle();
      }

      expect(byName('phone'), findsOneWidget);
      await tap(byName('mode'));
      expect(byName('email'), findsOneWidget);
      await tap(byName('mode'));
      await type('phone', '٥٠١٢٣٤٥٦٧');
      await tap(byName('submit'));
      expect(adapter.requests.single.data, {
        'username': '501234567',
        'areaCode': '971',
      });
      for (var i = 0; i < 6; i++) {
        expect(find.byKey(ValueKey('otp-cell-$i')), findsOneWidget);
      }
      await type('code', '٤٨٢٧');
      expect(
        tester.widget<EditableText>(editable('code')).controller.text,
        '4827',
      );
      await type('code', '482712');
      await tap(byName('submit'));
      await type('password', 'Example123');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(editable('code')).controller.text,
        isEmpty,
      );
      expect(
        (await repository.changePassword('Example123', 'Example123')).isLeft(),
        isTrue,
      );
      await tap(byName('resend'));
      expect(adapter.requests.last.path, 'resend-otp');
      await tap(find.byType(IconButton).first);
      expect(
        tester.widget<EditableText>(editable('phone')).controller.text,
        '501234567',
      );
      await tap(byName('submit'));
      await tap(byName('sign-in'));
      expect(router.current.name, SignInRoute.name);
      expect(
        router.stack.where((r) => r.name == SignInRoute.name),
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
