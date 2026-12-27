import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/dropdowns/base_reactive_drop_down.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/features/auth/data/repositories/pending_sign_in_repository.dart';
import 'package:one11_group/features/auth/domain/entities/dialing_country.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_credentials.dart';
import 'package:one11_group/features/auth/domain/entities/sign_in_result.dart';
import 'package:one11_group/features/auth/domain/repositories/sign_in_repository.dart';
import 'package:one11_group/features/auth/presentation/blocs/sign_in/sign_in_bloc.dart';
import 'package:one11_group/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:one11_group/features/auth/presentation/auth_destination.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ControlledSignInRepository implements SignInRepository {
  final response = Completer<Either<Failure, SignInResult>>();
  int calls = 0;
  SignInCredentials? credentials;

  @override
  Future<Either<Failure, SignInResult>> signIn(SignInCredentials value) {
    calls++;
    credentials = value;
    return response.future;
  }

  @override
  Future<Either<Failure, SignInResult>> signInWithUaePass() {
    calls++;
    return response.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);

  setUpAll(() async {
    final poppins = FontLoader('Poppins');
    for (final weight in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
      poppins.addFont(
        rootBundle.load('assets/fonts/Poppins/Poppins-$weight.ttf'),
      );
    }
    await poppins.load();
    await (FontLoader('Nunito')
          ..addFont(rootBundle.load('assets/fonts/Nunito/Nunito-Regular.ttf')))
        .load();
  });

  Future<GlobalKey> open(
    WidgetTester tester, {
    SignInRepository? repository,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    ValueChanged<AuthDestination>? onNavigate,
  }) async {
    await configureInjection('dev');
    if (repository != null) {
      await getIt.unregister<SignInRepository>();
      getIt.registerSingleton<SignInRepository>(repository);
    }
    getIt<SettingsBloc>().add(SettingsLanguageChanged(language));
    await getIt<SettingsBloc>().stream.first;
    getIt<SettingsBloc>().add(SettingsThemeChanged(theme));
    await getIt<SettingsBloc>().stream.first;
    final preview = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: preview, child: const App()));
    await tester.pumpAndSettle();
    unawaited(getIt<AppRouter>().push(SignInRoute(onNavigate: onNavigate)));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => precacheImage(
        Assets.icons.png.auth.logo.provider(),
        tester.element(find.byType(SignInScreen)),
      ),
    );
    await tester.pumpAndSettle();
    return preview;
  }

  final phoneField = find.descendant(
    of: find.byKey(const ValueKey('sign-in-phone')),
    matching: find.byType(EditableText),
  );
  final emailField = find.descendant(
    of: find.byKey(const ValueKey('sign-in-email')),
    matching: find.byType(EditableText),
  );
  final passwordField = find.descendant(
    of: find.byKey(const ValueKey('sign-in-password')),
    matching: find.byType(EditableText),
  );

  for (final size in [
    const Size(320, 568),
    const Size(393, 852),
    const Size(852, 393),
    const Size(768, 1024),
    const Size(280, 653),
    const Size(568, 320),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final scale in [1.0, 2.0, 3.0]) {
        for (final theme in [ThemeMode.light, ThemeMode.dark]) {
          testWidgets('sign-in fits $size ${language.code} $scale $theme', (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            final preview = await open(
              tester,
              language: language,
              theme: theme,
            );
            expect(tester.takeException(), isNull);
            expect(getIt<AppRouter>().current.name, SignInRoute.name);
            final context = tester.element(find.byType(SignInScreen));
            expect(
              Directionality.of(context),
              language == LanguageEnum.arabic
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            );
            final back = tester.getRect(
              find.byTooltip(language == LanguageEnum.arabic ? 'رجوع' : 'Back'),
            );
            if (language == LanguageEnum.english) {
              expect(back.center.dx, lessThan(size.width / 2));
            } else {
              expect(back.center.dx, greaterThan(size.width / 2));
            }
            final toggle = find.byKey(const ValueKey('sign-in-toggle-mode'));
            await tester.ensureVisible(toggle);
            await tester.pumpAndSettle();
            await tester.tap(toggle);
            await tester.pumpAndSettle();
            expect(emailField, findsOneWidget);
            expect(phoneField, findsNothing);
            expect(tester.takeException(), isNull);
            await tester.ensureVisible(toggle);
            await tester.pumpAndSettle();
            await tester.tap(toggle);
            await tester.pumpAndSettle();
            expect(phoneField, findsOneWidget);
            expect(tester.takeException(), isNull);

            if (const bool.fromEnvironment('SAVE_AUTH_PREVIEWS') &&
                size == const Size(393, 852) &&
                scale == 1) {
              final scroll = tester.state<ScrollableState>(
                find.byType(Scrollable).first,
              );
              scroll.position.jumpTo(0);
              await tester.pumpAndSettle();
              final boundary =
                  preview.currentContext!.findRenderObject()!
                      as RenderRepaintBoundary;
              await tester.runAsync(() async {
                final image = await boundary.toImage();
                final data = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                final output = File(
                  'tmp/sign-in-review/${language.code}-${theme.name}.png',
                );
                await output.parent.create(recursive: true);
                await output.writeAsBytes(data!.buffer.asUint8List());
                image.dispose();
              });
            }
          });
        }
      }
    }
  }

  testWidgets(
    'country search cancels without changes and supports Arabic names',
    (tester) async {
      await open(tester);
      final field = find.byType(BaseReactiveDropDown<DialingCountry>);
      final control = tester
          .widget<BaseReactiveDropDown<DialingCountry>>(field)
          .control;
      final original = control.value;
      await tester.ensureVisible(field);
      await tester.tap(field);
      await tester.pumpAndSettle();
      final search = find.byKey(const ValueKey('selection-search'));
      await tester.enterText(search, 'India');
      await tester.pumpAndSettle();
      Navigator.of(tester.element(search)).pop();
      await tester.pumpAndSettle();
      expect(control.value, original);
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(search).controller!.text, isEmpty);
      await tester.enterText(search, 'الهند');
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('India'));
      await tester.pumpAndSettle();
      expect(control.value, DialingCountry.india);
      control.markAsDisabled();
      await tester.pumpAndSettle();
      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(search, findsNothing);
    },
  );

  testWidgets(
    'phone validation, visibility, country selection and duplicate submission',
    (tester) async {
      final repository = _ControlledSignInRepository();
      await open(tester, repository: repository);
      final submit = find.byKey(const ValueKey('sign-in-submit'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.calls, 0);
      expect(
        tester
            .widget<ElevatedButton>(
              find.descendant(
                of: submit,
                matching: find.byType(ElevatedButton),
              ),
            )
            .onPressed,
        isNull,
      );
      await tester.enterText(phoneField, '');
      await tester.enterText(passwordField, 'existing-password');
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(repository.calls, 0);
      await tester.enterText(phoneField, '501234567');
      expect(tester.widget<EditableText>(passwordField).obscureText, isTrue);
      await tester.ensureVisible(find.byTooltip('Show password'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(passwordField).obscureText, isFalse);
      final country = find.byType(BaseReactiveDropDown<DialingCountry>);
      await tester.ensureVisible(country);
      await tester.pumpAndSettle();
      await tester.tap(country);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('selection-search')),
        '966',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Saudi Arabia'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pump();
      await tester.tap(submit);
      await tester.pump();
      expect(repository.calls, 1);
      final credentials = repository.credentials! as PhoneSignInCredentials;
      expect(credentials.callingCode, '+966');
      expect(credentials.nationalNumber, '501234567');
      expect(getIt<AuthBloc>().state, isNot(AuthStatus.authenticated));
      repository.response.complete(
        const Left(
          ServerFailure(errorCode: ServerErrorCode.serviceUnavailable),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'This service is currently unavailable. Please try again later.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('email mode validates email and preserves the password', (
    tester,
  ) async {
    final repository = _ControlledSignInRepository();
    await open(tester, repository: repository);
    await tester.enterText(
      passwordField,
      'p',
    ); // No registration strength policy.
    final toggle = find.byKey(const ValueKey('sign-in-toggle-mode'));
    await tester.ensureVisible(toggle);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(passwordField).controller.text, 'p');
    await tester.enterText(emailField, 'invalid');
    final submit = find.byKey(const ValueKey('sign-in-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(repository.calls, 0);
    expect(
      tester
          .widget<ElevatedButton>(
            find.descendant(of: submit, matching: find.byType(ElevatedButton)),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(emailField, 'user@example.com');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pump();
    expect(repository.calls, 1);
    expect(
      (repository.credentials! as EmailSignInCredentials).email,
      'user@example.com',
    );
    repository.response.complete(
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable)),
    );
    await tester.pumpAndSettle();
  });

  testWidgets('keyboard insets leave the password and submit reachable', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });
    await open(tester);
    await tester.enterText(passwordField, 'existing-password');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    final submit = find.byKey(const ValueKey('sign-in-submit'));
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(tester.getRect(submit).bottom, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });

  testWidgets('navigation callbacks and back use the existing router', (
    tester,
  ) async {
    final destinations = <AuthDestination>[];
    await open(tester, onNavigate: destinations.add);
    await tester.tap(find.text('Create an account'));
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(destinations, [
      AuthDestination.createAccount,
      AuthDestination.forgotPassword,
    ]);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, WelcomeRoute.name);
  });

  test('pending repository never creates an authenticated session', () async {
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthBloc(storage: storage);
    final bloc = SignInBloc(
      signInRepository: PendingSignInRepository(),
      session: auth,
    );
    addTearDown(bloc.close);
    addTearDown(auth.close);
    bloc.add(
      SignInRequested(
        const EmailSignInCredentials(
          email: 'user@example.com',
          password: 'password',
        ),
      ),
    );
    await bloc.stream.firstWhere(
      (s) => s is SignInSuccessful || s is SignInFailure,
    );
    expect(bloc.state, isA<SignInFailure>());
    bloc.add(SignInWithUaePassRequested());
    await bloc.stream.firstWhere(
      (s) => s is SignInSuccessful || s is SignInFailure,
    );
    expect(bloc.state, isA<SignInFailure>());
    expect(await storage.read(), isNull);
    expect(auth.state, isNot(AuthStatus.authenticated));
  });

  test(
    'future successful repository result is stored by shared AuthBloc',
    () async {
      final repository = _ControlledSignInRepository();
      final storage = TokenStorage(const FlutterSecureStorage());
      final auth = AuthBloc(storage: storage);
      final bloc = SignInBloc(signInRepository: repository, session: auth);
      addTearDown(bloc.close);
      addTearDown(auth.close);
      bloc.add(SignInWithUaePassRequested());
      repository.response.complete(
        const Right(
          SignInAuthenticated(SessionTokens(accessToken: 'test-only-token')),
        ),
      );
      await pumpEventQueue();
      expect(auth.state, AuthStatus.authenticated);
      expect(bloc.state, isA<SignInSuccessful>());
      expect((await storage.read())!.accessToken, 'test-only-token');
    },
  );

  test('leaving the screen ignores a late successful response', () async {
    final repository = _ControlledSignInRepository();
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthBloc(storage: storage);
    final bloc = SignInBloc(signInRepository: repository, session: auth);
    addTearDown(auth.close);
    bloc.add(SignInWithUaePassRequested());
    await bloc.close();
    repository.response.complete(
      const Right(
        SignInAuthenticated(SessionTokens(accessToken: 'test-only-token')),
      ),
    );
    await pumpEventQueue();
    expect(await storage.read(), isNull);
    expect(auth.state, isNot(AuthStatus.authenticated));
  });

  test('an older sign-in cannot replace a newer session', () async {
    final repository = _ControlledSignInRepository();
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthBloc(storage: storage);
    final bloc = SignInBloc(signInRepository: repository, session: auth);
    addTearDown(bloc.close);
    addTearDown(auth.close);
    bloc.add(SignInWithUaePassRequested());
    await auth.signIn(const SessionTokens(accessToken: 'newer-test-session'));
    repository.response.complete(
      const Right(
        SignInAuthenticated(SessionTokens(accessToken: 'older-test-session')),
      ),
    );
    await pumpEventQueue();
    expect((await storage.read())!.accessToken, 'newer-test-session');
    expect(bloc.state, isA<SignInFailure>());
  });
}
