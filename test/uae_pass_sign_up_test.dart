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
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/auth/data/repositories/pending_uae_pass_sign_up_repository.dart';
import 'package:one11_group/features/auth/domain/entities/registration_result.dart';
import 'package:one11_group/features/auth/domain/entities/uae_pass_sign_up_details.dart';
import 'package:one11_group/features/auth/domain/repositories/uae_pass_sign_up_repository.dart';
import 'package:one11_group/features/auth/presentation/auth_destination.dart';
import 'package:one11_group/features/auth/presentation/blocs/uae_pass_sign_up/uae_pass_sign_up_bloc.dart';
import 'package:one11_group/features/auth/presentation/screens/uae_pass_sign_up_screen.dart';
import 'package:one11_group/features/auth/presentation/ui-models/uae_pass_sign_up_input.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/auth_harness.dart';

class _Repository implements UaePassSignUpRepository {
  final response = Completer<Either<Failure, RegistrationResult>>();
  int calls = 0;
  UaePassSignUpDetails? details;
  @override
  Future<Either<Failure, RegistrationResult>> register(
    UaePassSignUpDetails value,
  ) {
    calls++;
    details = value;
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
    of: find.byKey(ValueKey('uae-pass-$name')),
    matching: find.byType(EditableText),
  );
  final register = find.byKey(const ValueKey('uae-pass-register'));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pump();
  }

  Future<GlobalKey> open(
    WidgetTester tester, {
    _Repository? repository,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    ValueChanged<AuthDestination>? onNavigate,
    ValueChanged<RegistrationVerificationRequired>? onVerificationRequired,
  }) => pumpAuthApp(
    tester,
    route: UaePassSignUpRoute(
      onNavigate: onNavigate,
      onVerificationRequired: onVerificationRequired,
    ),
    language: language,
    theme: theme,
    afterInjection: repository == null
        ? null
        : () async {
            await getIt.unregister<UaePassSignUpRepository>();
            getIt.registerSingleton<UaePassSignUpRepository>(repository);
          },
  );

  Future<void> date(WidgetTester tester) async {
    await tap(tester, find.byKey(const ValueKey('uae-pass-birth-date')));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    final picker = tester.widget<CalendarDatePicker>(
      find.byType(CalendarDatePicker),
    );
    expect(
      picker.lastDate.isAfter(DateUtils.dateOnly(DateTime.now())),
      isFalse,
    );
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  }

  Future<void> fill(
    WidgetTester tester, {
    String password = ' 12345678 ',
    String? confirmation,
  }) async {
    for (final entry in {
      'first-name': '  Alex  ',
      'last-name': ' Demo ',
      'email': ' user@example.com ',
      'phone': '501234567',
      'password': password,
      'confirm-password': confirmation ?? password,
    }.entries) {
      await tester.ensureVisible(field(entry.key));
      await tester.pumpAndSettle();
      await tester.enterText(field(entry.key), entry.value);
    }
    await date(tester);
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
          testWidgets('UAE PASS fits $size ${language.code} $scale $theme', (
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
            expect(getIt<AppRouter>().current.name, UaePassSignUpRoute.name);
            expect(
              Directionality.of(
                tester.element(find.byType(UaePassSignUpScreen)),
              ),
              language == LanguageEnum.arabic
                  ? TextDirection.rtl
                  : TextDirection.ltr,
            );
            final mobile = find.byKey(
              const ValueKey('uae-pass-mobile-sign-in'),
            );
            await tester.ensureVisible(mobile);
            await tester.pumpAndSettle();
            expect(
              tester.getRect(mobile).bottom,
              lessThanOrEqualTo(size.height),
            );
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
                  'tmp/uae-pass-review/${language.code}-${theme.name}.png',
                );
                await output.parent.create(recursive: true);
                await output.writeAsBytes(data!.buffer.asUint8List());
                image.dispose();
              });
              if (language == LanguageEnum.english &&
                  theme == ThemeMode.light) {
                scroll.position.jumpTo(scroll.position.maxScrollExtent);
                await tester.pumpAndSettle();
                await tester.runAsync(() async {
                  final image = await boundary.toImage();
                  final data = await image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  await File(
                    'tmp/uae-pass-review/en-light-bottom.png',
                  ).writeAsBytes(data!.buffer.asUint8List());
                  image.dispose();
                });
              }
            }
          });
        }
      }
    }
  }

  testWidgets(
    'required fields prevent submission while Emirates ID remains optional',
    (tester) async {
      final repository = _Repository();
      await open(tester, repository: repository);
      await tap(tester, register);
      await tester.pumpAndSettle();
      expect(repository.calls, 0);
      expect(find.text('This field is required'), findsNWidgets(7));
    },
  );

  testWidgets(
    'birth date starts with years, formats the date and preserves it',
    (tester) async {
      await open(tester);
      final dob = find.byKey(const ValueKey('uae-pass-birth-date'));
      await tap(tester, dob);
      await tester.pumpAndSettle();
      final dialog = tester.widget<DatePickerDialog>(
        find.byType(DatePickerDialog),
      );
      expect(dialog.helpText, 'Date of birth');
      expect(dialog.initialEntryMode, DatePickerEntryMode.calendarOnly);
      expect(dialog.initialCalendarMode, DatePickerMode.year);
      expect(find.byType(YearPicker), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: dob, matching: find.text('Date of birth')),
        findsOneWidget,
      );

      await tap(tester, dob);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('1995'),
        -250,
        scrollable: find.descendant(
          of: find.byType(YearPicker),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(find.text('1995'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      final month = DateTime.now().month.toString().padLeft(2, '0');
      expect(
        find.descendant(of: dob, matching: find.text('15 / $month / 1995')),
        findsOneWidget,
      );
      await tap(tester, dob);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<DatePickerDialog>(find.byType(DatePickerDialog))
            .initialDate,
        DateTime(1995, DateTime.now().month, 15),
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('15 / $month / 1995'), findsOneWidget);
    },
  );

  testWidgets(
    'DOB selection, matching passwords, optional ID and duplicate prevention',
    (tester) async {
      final repository = _Repository();
      RegistrationVerificationRequired? challenge;
      await open(
        tester,
        repository: repository,
        onVerificationRequired: (value) => challenge = value,
      );
      await fill(tester, confirmation: 'different-password');
      await tap(tester, register);
      await tester.pumpAndSettle();
      expect(repository.calls, 0);
      expect(find.text('Passwords do not match.'), findsOneWidget);
      await tester.ensureVisible(field('confirm-password'));
      await tester.pumpAndSettle();
      await tester.enterText(field('confirm-password'), ' 12345678 ');
      await tap(tester, register);
      await tester.tap(register);
      await tester.pump();
      expect(repository.calls, 1);
      expect(repository.details!.emiratesId, isNull);
      expect(repository.details!.firstName, 'Alex');
      expect(repository.details!.lastName, 'Demo');
      expect(repository.details!.email, 'user@example.com');
      expect(repository.details!.password, ' 12345678 ');
      expect(repository.details!.callingCode, '+971');
      expect(repository.details!.acceptedTerms, isTrue);
      expect(
        repository.details!.dateOfBirth,
        DateUtils.dateOnly(DateTime.now()),
      );
      repository.response.complete(
        const Right(
          RegistrationVerificationRequired(reference: 'backend-test-reference'),
        ),
      );
      await tester.pumpAndSettle();
      expect(challenge!.reference, 'backend-test-reference');
      expect(getIt<AuthBloc>().state, isNot(AuthStatus.authenticated));
      expect(await getIt<TokenStorage>().read(), isNull);
    },
  );

  testWidgets('password visibility toggles are independent', (tester) async {
    await open(tester);
    final first = find.descendant(
      of: find.byKey(const ValueKey('uae-pass-password')),
      matching: find.byTooltip('Show password'),
    );
    await tap(tester, first);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(field('password')).obscureText, isFalse);
    expect(
      tester.widget<EditableText>(field('confirm-password')).obscureText,
      isTrue,
    );
  });

  testWidgets('legal actions preserve the form and do not register', (
    tester,
  ) async {
    final repository = _Repository();
    final actions = <AuthDestination>[];
    await open(tester, repository: repository, onNavigate: actions.add);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('uae-pass-legal')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('Terms of Service'));
    await tester.pumpAndSettle();
    await tester.tapOnText(find.textRange.ofSubstring('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(actions, [AuthDestination.terms, AuthDestination.privacy]);
    expect(repository.calls, 0);
  });

  testWidgets('mobile sign-in returns to a fresh phone form', (tester) async {
    await open(tester);
    await tap(tester, find.byKey(const ValueKey('uae-pass-mobile-sign-in')));
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, SignInRoute.name);
    expect(find.byKey(const ValueKey('sign-in-phone')), findsOneWidget);
    expect(
      getIt<AppRouter>().stack.where((route) => route.name == SignInRoute.name),
      hasLength(1),
    );
    expect(
      getIt<AppRouter>().stack.any(
        (route) => route.name == UaePassSignUpRoute.name,
      ),
      isFalse,
    );
  });

  testWidgets('small-screen keyboard keeps Register reachable', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });
    await open(tester);
    await tester.ensureVisible(field('confirm-password'));
    await tester.pumpAndSettle();
    await tester.enterText(field('confirm-password'), 'password123');
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    await tester.ensureVisible(register);
    await tester.pumpAndSettle();
    expect(tester.getRect(register).bottom, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });

  test(
    'generated form revalidates confirmation after changing the password',
    () {
      final form = UaePassSignUpInputForm.formElements(
        const UaePassSignUpInput(
          password: 'password123',
          confirmPassword: 'password123',
        ),
      );
      addTearDown(form.dispose);
      expect(form.control('confirmPassword').hasError('mustMatch'), isFalse);
      form.control('password').updateValue('new-password');
      expect(form.control('confirmPassword').hasError('mustMatch'), isTrue);
      form.control('confirmPassword').updateValue('new-password');
      expect(form.control('confirmPassword').hasError('mustMatch'), isFalse);
      form.control('confirmPassword').updateValue('');
      expect(form.control('confirmPassword').hasError('required'), isTrue);
    },
  );

  test('generated form rejects future birth dates', () {
    final form = UaePassSignUpInputForm.formElements(
      UaePassSignUpInput(
        dateOfBirth: DateTime.now().add(const Duration(days: 1)),
      ),
    );
    addTearDown(form.dispose);
    expect(form.control('dateOfBirth').hasError('birthDateInFuture'), isTrue);
  });

  UaePassSignUpDetails details() => UaePassSignUpDetails(
    firstName: 'Test',
    lastName: 'User',
    dateOfBirth: DateTime(2000, 1, 1),
    email: 'test@example.com',
    callingCode: '+971',
    nationalNumber: '501234567',
    password: 'test-only-password',
    acceptedTerms: true,
  );

  test(
    'pending integration never produces a verification or session',
    () async {
      final storage = TokenStorage(const FlutterSecureStorage());
      final auth = AuthBloc(storage: storage);
      final bloc = UaePassSignUpBloc(
        uaePassSignUpRepository: PendingUaePassSignUpRepository(),
        session: auth,
      );
      addTearDown(bloc.close);
      addTearDown(auth.close);
      bloc.add(UaePassSignUpRequested(details()));
      await bloc.stream.firstWhere(
        (s) => s is UaePassSignUpSuccessful || s is UaePassSignUpFailure,
      );
      expect(bloc.state, isA<UaePassSignUpFailure>());
      expect(await storage.read(), isNull);
      expect(auth.state, isNot(AuthStatus.authenticated));
    },
  );

  test('leaving signup discards a late authenticated response', () async {
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthBloc(storage: storage);
    final repository = _Repository();
    final bloc = UaePassSignUpBloc(
      uaePassSignUpRepository: repository,
      session: auth,
    );
    addTearDown(auth.close);
    bloc.add(UaePassSignUpRequested(details()));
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
  });

  test('stale signup response cannot replace a newer session', () async {
    final storage = TokenStorage(const FlutterSecureStorage());
    final auth = AuthBloc(storage: storage);
    final repository = _Repository();
    final bloc = UaePassSignUpBloc(
      uaePassSignUpRepository: repository,
      session: auth,
    );
    addTearDown(bloc.close);
    addTearDown(auth.close);
    bloc.add(UaePassSignUpRequested(details()));
    await auth.signIn(const SessionTokens(accessToken: 'newer-test-session'));
    repository.response.complete(
      const Right(
        RegistrationAuthenticated(
          SessionTokens(accessToken: 'older-test-session'),
        ),
      ),
    );
    await pumpEventQueue();
    expect((await storage.read())!.accessToken, 'newer-test-session');
    expect(bloc.state, isA<UaePassSignUpFailure>());
  });
}
