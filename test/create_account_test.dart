import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/blocs/request/request_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/auth/data/repositories/pending_registration_repository.dart';
import 'package:one11_group/features/auth/domain/entities/registration_details.dart';
import 'package:one11_group/features/auth/domain/entities/registration_result.dart';
import 'package:one11_group/features/auth/domain/repositories/registration_repository.dart';
import 'package:one11_group/features/auth/presentation/auth_destination.dart';
import 'package:one11_group/features/auth/presentation/blocs/create_account_cubit.dart';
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
    String password = 'password123',
  }) async {
    for (final entry in {
      'name': '  李雷  ',
      'phone': '501234567',
      'email': ' user@example.com ',
      'password': password,
    }.entries) {
      await tester.ensureVisible(field(entry.key));
      await tester.pumpAndSettle();
      await tester.enterText(field(entry.key), entry.value);
    }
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
    'validation and consent prevent registration; short passwords are explained',
    (tester) async {
      final repository = _RegistrationRepository();
      await open(tester, repository: repository);
      await tap(tester, submit);
      await tester.pumpAndSettle();
      expect(repository.calls, 0);
      expect(find.text('This field is required'), findsNWidgets(4));
      expect(
        find.text('Please accept the Terms of Service and Privacy Policy.'),
        findsOneWidget,
      );
      await fill(tester, password: '1234567');
      await tap(tester, find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tap(tester, submit);
      await tester.pumpAndSettle();
      expect(find.text('Use at least 8 characters.'), findsOneWidget);
      expect(repository.calls, 0);
    },
  );

  testWidgets(
    'trimmed values, unchanged password, duplicate prevention and verification handoff',
    (tester) async {
      final repository = _RegistrationRepository();
      RegistrationVerificationRequired? challenge;
      await open(
        tester,
        repository: repository,
        onVerificationRequired: (value) => challenge = value,
      );
      await fill(tester, password: ' 12345678 ');
      await tap(tester, find.byType(Checkbox));
      await tester.pumpAndSettle();
      await tap(tester, submit);
      await tester.tap(submit);
      await tester.pump();
      expect(repository.calls, 1);
      expect(repository.details!.fullName, '李雷');
      expect(repository.details!.email, 'user@example.com');
      expect(repository.details!.password, ' 12345678 ');
      expect(repository.details!.callingCode, '+971');
      expect(repository.details!.acceptedTerms, isTrue);
      repository.response.complete(
        const Right(
          RegistrationVerificationRequired(reference: 'backend-test-reference'),
        ),
      );
      await tester.pumpAndSettle();
      expect(challenge!.reference, 'backend-test-reference');
      expect(getIt<AuthCubit>().state, isNot(AuthStatus.authenticated));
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
    final auth = AuthCubit(storage);
    final cubit = CreateAccountCubit(PendingRegistrationRepository(), auth);
    addTearDown(cubit.close);
    addTearDown(auth.close);
    await cubit.registerWithUaePass(acceptedTerms: true);
    expect(cubit.state.status, RequestStatus.failure);
    expect(await storage.read(), isNull);
    expect(auth.state, isNot(AuthStatus.authenticated));
  });

  test(
    'late verified provider response cannot sign in after disposal',
    () async {
      final repository = _RegistrationRepository();
      final storage = TokenStorage(const FlutterSecureStorage());
      final auth = AuthCubit(storage);
      final cubit = CreateAccountCubit(repository, auth);
      addTearDown(auth.close);
      final request = cubit.registerWithUaePass(acceptedTerms: true);
      await cubit.close();
      repository.response.complete(
        const Right(
          RegistrationAuthenticated(
            SessionTokens(accessToken: 'test-only-token'),
          ),
        ),
      );
      await request;
      expect(await storage.read(), isNull);
      expect(auth.state, isNot(AuthStatus.authenticated));
    },
  );

  test('a real verified outcome uses secure shared authentication', () async {
    final repository = _RegistrationRepository();
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthCubit(storage);
    final cubit = CreateAccountCubit(repository, auth);
    addTearDown(cubit.close);
    addTearDown(auth.close);
    final request = cubit.registerWithUaePass(acceptedTerms: true);
    repository.response.complete(
      const Right(
        RegistrationAuthenticated(
          SessionTokens(accessToken: 'test-only-token'),
        ),
      ),
    );
    await request;
    expect(auth.state, AuthStatus.authenticated);
    expect((await storage.read())!.accessToken, 'test-only-token');
  });
}
