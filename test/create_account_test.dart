import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reactive_forms/reactive_forms.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/auth/data/repositories/pending_registration_repository.dart';
import 'package:one11_group/features/auth/domain/entities/registration_details.dart';
import 'package:one11_group/features/auth/domain/entities/registration_result.dart';
import 'package:one11_group/features/auth/domain/repositories/registration_repository.dart';
import 'package:one11_group/features/auth/presentation/auth_destination.dart';
import 'package:one11_group/features/auth/presentation/blocs/create_account/create_account_bloc.dart';
import 'package:one11_group/features/auth/presentation/screens/create_account_screen.dart';
import 'package:one11_group/features/auth/presentation/widgets/registration_consent.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/auth_harness.dart';

class _RegistrationRepository implements RegistrationRepository {
  final response = Completer<Either<Failure, RegistrationResult>>();
  int calls = 0;
  int providerCalls = 0;
  RegistrationDetails? details;
  bool? providerConsent;

  @override
  Future<Either<Failure, RegistrationResult>> register(
    RegistrationDetails value,
  ) {
    calls++;
    details = value;
    return response.future;
  }

  @override
  Future<Either<Failure, RegistrationResult>> registerWithUaePass({
    required bool acceptedTerms,
  }) {
    providerCalls++;
    providerConsent = acceptedTerms;
    return response.future;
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

  Finder field(String name) => find.descendant(
    of: find.byKey(ValueKey('create-account-$name')),
    matching: find.byType(EditableText),
  );
  final submit = find.byKey(const ValueKey('create-account-submit'));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pump();
  }

  Future<GlobalKey> open(
    WidgetTester tester, {
    _RegistrationRepository? repository,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    ValueChanged<AuthDestination>? onNavigate,
    ValueChanged<RegistrationVerificationRequired>? onVerificationRequired,
  }) => pumpAuthApp(
    tester,
    route: CreateAccountRoute(
      onNavigate: onNavigate,
      onVerificationRequired: onVerificationRequired,
    ),
    language: language,
    theme: theme,
    afterInjection: repository == null
        ? null
        : () async {
            await getIt.unregister<RegistrationRepository>();
            getIt.registerSingleton<RegistrationRepository>(repository);
          },
  );

  Future<void> fill(
    WidgetTester tester, {
    String password = 'Password123',
  }) async {
    for (final entry in {
      'name': '  李雷  ',
      'last-name': '  陈  ',
      'phone': '501234567',
      'email': 'user@example.com',
      'password': password,
      'confirm-password': password,
    }.entries) {
      await tester.ensureVisible(field(entry.key));
      await tester.pumpAndSettle();
      await tester.enterText(field(entry.key), entry.value);
    }
    tester
        .widget<ReactiveForm>(find.byType(ReactiveForm).first)
        .formGroup
        .control('dateOfBirth')
        .updateValue(DateTime(1990, 1, 31));
  }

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
          testWidgets('registration fits $size ${language.code} $scale $theme', (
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
            expect(getIt<AppRouter>().current.name, CreateAccountRoute.name);
            final context = tester.element(find.byType(CreateAccountScreen));
            expect(
              Directionality.of(context),
              language == LanguageEnum.arabic
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            );
            final provider = find.byKey(
              const ValueKey('create-account-uae-pass'),
            );
            await tester.ensureVisible(provider);
            await tester.pumpAndSettle();
            expect(tester.getRect(provider).left, greaterThanOrEqualTo(0));
            expect(
              tester.getRect(provider).right,
              lessThanOrEqualTo(size.width),
            );
            expect(tester.takeException(), isNull);
            if (const bool.fromEnvironment('SAVE_AUTH_PREVIEWS') &&
                size == const Size(393, 852) &&
                scale == 1) {
              tester
                  .state<ScrollableState>(find.byType(Scrollable).first)
                  .position
                  .jumpTo(0);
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
                  'tmp/create-account-review/${language.code}-${theme.name}.png',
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
    'Continue enables only when every required field is valid and consent is accepted',
    (tester) async {
      final repository = _RegistrationRepository();
      await open(tester, repository: repository);
      bool enabled() =>
          tester
              .widget<ElevatedButton>(
                find.descendant(
                  of: submit,
                  matching: find.byType(ElevatedButton),
                ),
              )
              .onPressed !=
          null;
      expect(enabled(), isFalse);
      await fill(tester);
      await tester.pumpAndSettle();
      expect(enabled(), isFalse, reason: 'Consent is still missing');
      await tap(tester, find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(enabled(), isTrue);
      final group = tester
          .widget<ReactiveForm>(find.byType(ReactiveForm).first)
          .formGroup;
      for (final name in [
        'firstName',
        'lastName',
        'dateOfBirth',
        'country',
        'phone',
        'email',
        'password',
        'confirmPassword',
      ]) {
        final control = group.control(name);
        final original = control.value;
        control.updateValue(null);
        await tester.pumpAndSettle();
        expect(enabled(), isFalse, reason: '$name is missing');
        control.updateValue(original);
        await tester.pumpAndSettle();
        expect(enabled(), isTrue, reason: '$name is restored');
      }
      group.control('email').updateValue('invalid-email');
      await tester.pumpAndSettle();
      expect(enabled(), isFalse);
      group.control('email').updateValue('user@example.com');
      group.control('password').updateValue('password123');
      group.control('confirmPassword').updateValue('password123');
      await tester.pumpAndSettle();
      expect(enabled(), isFalse, reason: 'Password policy is not met');
      group.control('password').updateValue('Password123');
      await tester.pumpAndSettle();
      expect(enabled(), isFalse, reason: 'Confirmation differs');
      group.control('confirmPassword').updateValue('Password123');
      await tester.pumpAndSettle();
      expect(enabled(), isTrue);
      await tap(tester, find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect(enabled(), isFalse);
      expect(repository.calls, 0);
    },
  );

  testWidgets(
    'trimmed values, unchanged password, duplicate prevention and sign-in handoff',
    (tester) async {
      final repository = _RegistrationRepository();
      final destinations = <AuthDestination>[];
      await open(tester, repository: repository, onNavigate: destinations.add);
      await fill(tester, password: ' Abc12345 ');
      await tap(tester, find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tap(tester, submit);
      await tester.tap(submit);
      await tester.pump();
      expect(repository.calls, 1);
      expect(repository.details!.firstName, '李雷');
      expect(repository.details!.email, 'user@example.com');
      expect(repository.details!.password, ' Abc12345 ');
      expect(repository.details!.passwordConfirmation, ' Abc12345 ');
      expect(repository.details!.lastName, '陈');
      expect(repository.details!.dateOfBirth, DateTime(1990, 1, 31));
      expect(repository.details!.callingCode, '+971');
      expect(repository.details!.acceptedTerms, isTrue);
      repository.response.complete(const Right(RegistrationCreated()));
      await tester.pumpAndSettle();
      expect(destinations, [AuthDestination.signIn]);
      expect(find.textContaining('verification code sent'), findsNothing);
      expect(getIt<AuthBloc>().state, isNot(AuthStatus.authenticated));
      expect(await getIt<TokenStorage>().read(), isNull);
    },
  );

  testWidgets('legal links do not accept terms or submit the form', (
    tester,
  ) async {
    final destinations = <AuthDestination>[];
    final repository = _RegistrationRepository();
    await open(tester, repository: repository, onNavigate: destinations.add);
    await tester.ensureVisible(find.byType(RegistrationConsent));
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('Terms of Service'));
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(destinations, [AuthDestination.terms, AuthDestination.privacy]);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(repository.calls, 0);
  });

  testWidgets('422 errors attach to matching controls and clear when edited', (
    tester,
  ) async {
    final repository = _RegistrationRepository();
    await open(tester, repository: repository);
    await fill(tester);
    await tap(tester, find.byType(Checkbox));
    await tap(tester, submit);
    repository.response.complete(
      const Left(
        ServerFailure(
          errorCode: ServerErrorCode.wrongInput,
          statusCode: 422,
          message: 'Please check your details.',
          fieldErrors: {
            'email': ['Email already registered.'],
            'mobile': ['Mobile already registered.'],
            'lastName': ['Please check the family name.'],
            'dob': ['Please check the birth date.'],
            'password_confirmation': ['Please confirm your password.'],
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final group = tester
        .widget<ReactiveForm>(find.byType(ReactiveForm).first)
        .formGroup;
    expect(
      group.control('email').errors['server'],
      'Email already registered.',
    );
    expect(
      group.control('phone').errors['server'],
      'Mobile already registered.',
    );
    expect(
      group.control('lastName').errors['server'],
      'Please check the family name.',
    );
    expect(
      group.control('dateOfBirth').errors['server'],
      'Please check the birth date.',
    );
    expect(
      group.control('confirmPassword').errors['server'],
      'Please confirm your password.',
    );
    await tester.ensureVisible(field('email'));
    await tester.enterText(field('email'), 'different@example.com');
    await tester.pumpAndSettle();
    expect(group.control('email').hasError('server'), isFalse);
    expect(group.control('phone').hasError('server'), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    '429 disables submit, retains entered data and cancels its timer on exit',
    (tester) async {
      final repository = _RegistrationRepository();
      await open(tester, repository: repository);
      await fill(tester);
      await tap(tester, find.byType(Checkbox));
      await tap(tester, submit);
      repository.response.complete(
        const Left(
          ServerFailure(
            errorCode: ServerErrorCode.tooManyRequests,
            statusCode: 429,
            message: 'Too many registration attempts.',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('registration-cooldown')),
        findsOneWidget,
      );
      final button = find.descendant(
        of: submit,
        matching: find.byType(ElevatedButton),
      );
      expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
      expect(
        tester.widget<EditableText>(field('email')).controller.text,
        'user@example.com',
      );
      expect(repository.calls, 1);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 61));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'successful signup returns to the existing login without an OTP message',
    (tester) async {
      final repository = _RegistrationRepository();
      await pumpAuthApp(
        tester,
        route: SignInRoute(),
        afterInjection: () async {
          await getIt.unregister<RegistrationRepository>();
          getIt.registerSingleton<RegistrationRepository>(repository);
        },
      );
      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      await fill(tester);
      await tap(tester, find.byType(Checkbox));
      await tap(tester, submit);
      repository.response.complete(const Right(RegistrationCreated()));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
      expect(
        getIt<AppRouter>().stack.where(
          (entry) => entry.name == SignInRoute.name,
        ),
        hasLength(1),
      );
      expect(
        find.text('Account created. Please sign in to verify your account.'),
        findsOneWidget,
      );
      expect(await getIt<TokenStorage>().read(), isNull);
      expect(getIt<AuthBloc>().state, isNot(AuthStatus.authenticated));
    },
  );

  testWidgets(
    'UAE PASS opens its signup form without submitting manual registration',
    (tester) async {
      final repository = _RegistrationRepository();
      await open(tester, repository: repository);
      await tap(tester, find.byKey(const ValueKey('create-account-uae-pass')));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, UaePassSignUpRoute.name);
      expect(
        find.byKey(const ValueKey('uae-pass-emirates-id')),
        findsOneWidget,
      );
      expect(repository.calls, 0);
      expect(repository.providerCalls, 0);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, CreateAccountRoute.name);
    },
  );

  testWidgets(
    'sign-in opens registration and returns without duplicating sign-in',
    (tester) async {
      await pumpAuthApp(tester, route: SignInRoute());
      await tester.tap(find.text('Create an account'));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, CreateAccountRoute.name);
      await tester.tap(find.byKey(const ValueKey('create-account-sign-in')));
      await tester.pumpAndSettle();
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
      expect(
        getIt<AppRouter>().stack.where(
          (entry) => entry.name == SignInRoute.name,
        ),
        hasLength(1),
      );
    },
  );

  testWidgets('password remains reachable above a small-screen keyboard', (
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
    await tester.ensureVisible(field('password'));
    await tester.pumpAndSettle();
    await tester.enterText(field('password'), 'password123');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    expect(tester.getRect(submit).bottom, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });

  test('pending repository never sends a code or creates a session', () async {
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthBloc(storage: storage);
    final bloc = CreateAccountBloc(
      registrationRepository: PendingRegistrationRepository(),
      session: auth,
    );
    addTearDown(bloc.close);
    addTearDown(auth.close);
    bloc.add(CreateAccountWithUaePassRequested(acceptedTerms: true));
    await bloc.stream.firstWhere(
      (s) => s is CreateAccountSuccessful || s is CreateAccountFailure,
    );
    expect(bloc.state, isA<CreateAccountFailure>());
    expect(await storage.read(), isNull);
    expect(auth.state, isNot(AuthStatus.authenticated));
  });

  test(
    'late verified provider response cannot sign in after disposal',
    () async {
      final repository = _RegistrationRepository();
      final storage = TokenStorage(const FlutterSecureStorage());
      final auth = AuthBloc(storage: storage);
      final bloc = CreateAccountBloc(
        registrationRepository: repository,
        session: auth,
      );
      addTearDown(auth.close);
      bloc.add(CreateAccountWithUaePassRequested(acceptedTerms: true));
      await bloc.close();
      repository.response.complete(
        const Right(
          RegistrationAuthenticated(
            SessionTokens(accessToken: 'test-only-token'),
          ),
        ),
      );
      await pumpEventQueue();
      expect(await storage.read(), isNull);
      expect(auth.state, isNot(AuthStatus.authenticated));
    },
  );

  test('a real verified outcome uses secure shared authentication', () async {
    final repository = _RegistrationRepository();
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthBloc(storage: storage);
    final bloc = CreateAccountBloc(
      registrationRepository: repository,
      session: auth,
    );
    addTearDown(bloc.close);
    addTearDown(auth.close);
    bloc.add(CreateAccountWithUaePassRequested(acceptedTerms: true));
    repository.response.complete(
      const Right(
        RegistrationAuthenticated(
          SessionTokens(accessToken: 'test-only-token'),
        ),
      ),
    );
    await pumpEventQueue();
    expect(auth.state, AuthStatus.authenticated);
    expect((await storage.read())!.accessToken, 'test-only-token');
  });
}
