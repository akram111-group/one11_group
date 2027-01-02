import 'package:auto_route/auto_route.dart' show PageRouteInfo;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/app_share_utils.dart';
import 'package:one11_group/core/utils/launcher_utils.dart';
import 'package:one11_group/features/visa/domain/entities/visa_requirements.dart';
import '../integration_test/fixtures/visa_actions_fixture.dart';
import 'package:one11_group/features/visa/domain/entities/visa_selection.dart';
import 'package:one11_group/features/visa/domain/repositories/visa_repository.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/repositories/portal_access_repository_impl.dart';
import 'package:one11_group/core/domain/repositories/portal_access_repository.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/account/domain/repositories/account_repository.dart';
import 'package:one11_group/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:one11_group/features/support/domain/repositories/support_repository.dart';
import 'package:one11_group/features/support/presentation/screens/support_screen.dart';
import '../integration_test/fixtures/support_fixture.dart';
import '../integration_test/fixtures/visa_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        150,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await Scrollable.ensureVisible(tester.element(finder));
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    VisaFixture? fixture,
    SupportFixture? support,
    ValueChanged<VisaCheckRequest>? onApply,
    VisaCheckRequest? request,
    VisaShareFixture? share,
    VisaLauncherFixture? launcher,
    bool fromForm = false,
  }) async {
    final repo = fixture ?? VisaFixture();
    final selected =
        request ??
        VisaCheckRequest(
          passport: repo.options.passports.first,
          destination: repo.options.destinations.firstWhere(
            (c) => c.id == 'AO',
          ),
        );
    if (fromForm) {
      repo.options = VisaOptions(
        passports: repo.options.passports,
        destinations: repo.options.destinations,
        residencyPermits: repo.options.residencyPermits,
        initialPassportId: selected.passport.id,
        initialDestinationId: selected.destination.id,
      );
    }
    final PageRouteInfo route = fromForm
        ? VisaRoute()
        : VisaRequirementsRoute(
            request: selected,
            requirements:
                (await repo.getRequirements(
                      selected,
                    )).getOrElse(() => fail('Missing report'))
                    as VisaRequirements,
            onApply: onApply,
          );
    await pumpAuthApp(
      tester,
      route: route,
      language: language,
      theme: theme,
      afterInjection: () async {
        if (support != null) {
          await getIt.unregister<SupportRepository>();
          getIt.registerSingleton<SupportRepository>(support);
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'visa-test'),
          );
        } else {
          await getIt.unregister<PortalAccessRepository>();
          getIt.registerSingleton<PortalAccessRepository>(
            PortalAccessRepositoryImpl(
              getIt<AuthBloc>(),
              getIt<AccountRepository>(),
            ),
          );
        }
        await getIt.unregister<VisaRepository>();
        getIt.registerSingleton<VisaRepository>(repo);
        await getIt.unregister<AppShareUtils>();
        getIt.registerSingleton<AppShareUtils>(share ?? VisaShareFixture());
        await getIt.unregister<LauncherUtils>();
        getIt.registerSingleton<LauncherUtils>(
          launcher ?? VisaLauncherFixture(),
        );
      },
    );
    if (fromForm) {
      final check = find.byKey(const ValueKey('visa-check'));
      await reveal(tester, check);
      await tester.tap(check);
      await tester.pumpAndSettle();
    }
  }

  for (final size in [
    const Size(280, 653),
    const Size(320, 568),
    const Size(393, 852),
    const Size(568, 320),
    const Size(768, 1024),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0, 3.0]) {
          testWidgets(
            'Visa requirements fit $size $language $theme scale=$scale',
            (tester) async {
              tester.view.devicePixelRatio = 1;
              tester.view.physicalSize = size;
              tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
              tester.view.viewPadding = const FakeViewPadding(
                top: 24,
                bottom: 24,
              );
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              addTearDown(() {
                tester.view.resetDevicePixelRatio();
                tester.view.resetPhysicalSize();
                tester.view.resetPadding();
                tester.view.resetViewPadding();
                tester.platformDispatcher.clearTextScaleFactorTestValue();
              });
              await open(tester, language: language, theme: theme);
              expect(tester.takeException(), isNull);
              final button = find.byKey(const ValueKey('visa-help-apply'));
              await reveal(tester, button);
              expect(button.hitTestable(), findsOneWidget);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }
  testWidgets(
    'Share contains the displayed route, sections, source and preview context',
    (tester) async {
      final share = VisaShareFixture();
      await open(tester, share: share);
      await tester.tap(find.byKey(const ValueKey('visa-share')));
      await tester.pumpAndSettle();
      expect(share.calls, 1);
      expect(share.text, contains('United Arab Emirates to Angola'));
      expect(share.text, contains('Design preview'));
      expect(share.text, contains('Visa requirements'));
      expect(share.text, contains('Travel document'));
      expect(share.text, contains('Health information'));
      expect(share.text, contains('https://smevisa.gov.ao'));
      expect(share.text, contains('IATA'));
    },
  );
  testWidgets('Application link opens the exact provided HTTPS destination', (
    tester,
  ) async {
    final launcher = VisaLauncherFixture();
    await open(tester, launcher: launcher);
    final link = find.byKey(const ValueKey('visa-link-online'));
    await reveal(tester, link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(launcher.uri, Uri.https('smevisa.gov.ao'));
  });
  testWidgets(
    'Help opens guarded Support once without submitting a ticket and returns to results',
    (tester) async {
      final support = SupportFixture();
      await open(tester, support: support);
      final button = find.byKey(const ValueKey('visa-help-apply'));
      await reveal(tester, button);
      await tester.tap(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(SupportScreen), findsOneWidget);
      expect(support.submissions, 0);
      await getIt<AppRouter>().maybePop();
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
    },
  );

  testWidgets(
    'Guests must sign in for visa help and can cancel back to the result',
    (tester) async {
      await open(tester);
      final button = find.byKey(const ValueKey('visa-help-apply'));
      await reveal(tester, button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.byType(SignInScreen), findsOneWidget);
      expect(find.byType(SupportScreen), findsNothing);
      await getIt<AppRouter>().maybePop();
      await tester.pumpAndSettle();
      expect(button.hitTestable(), findsOneWidget);
    },
  );

  testWidgets('Help action receives the exact selected request', (
    tester,
  ) async {
    final repo = VisaFixture();
    VisaCheckRequest? received;
    await open(tester, fixture: repo, onApply: (request) => received = request);
    final button = find.byKey(const ValueKey('visa-help-apply'));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(identical(received, repo.lastRequest), isTrue);
  });
  testWidgets('Failed share re-enables the button and reports failure', (
    tester,
  ) async {
    final share = VisaShareFixture()..fail = true;
    await open(tester, share: share);
    await tester.tap(find.byKey(const ValueKey('visa-share')));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    share.fail = false;
    await tester.tap(find.byKey(const ValueKey('visa-share')));
    await tester.pumpAndSettle();
    expect(share.calls, 2);
  });
  testWidgets('Visa service errors keep Retry and hide provider diagnostics', (
    tester,
  ) async {
    const raw =
        'Timatic document check failed. Status: N/A. Response: No response body.';
    final repo = VisaFixture()
      ..requirementsFailure = const ServerFailure(
        errorCode: ServerErrorCode.serverError,
        statusCode: 500,
        message: raw,
      );
    await open(tester, fixture: repo, fromForm: true);
    expect(find.text(raw), findsNothing);
    expect(
      find.text(
        'This service is currently unavailable. Please try again later.',
      ),
      findsOneWidget,
    );
    expect(find.text('Visa required'), findsNothing);
    expect(find.byKey(const ValueKey('visa-retry')), findsOneWidget);
    expect(find.byKey(const ValueKey('visa-contact-support')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('visa-dialog-close')));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Angola'), findsOneWidget);
  });

  testWidgets('Requirements retry keeps the selected request', (tester) async {
    final repo = VisaFixture()
      ..requirementsFailure = const ServerFailure(
        errorCode: ServerErrorCode.timeout,
      );
    await open(tester, fixture: repo, fromForm: true);
    expect(find.byKey(const ValueKey('visa-check-error')), findsOneWidget);
    final request = repo.lastRequest;
    repo.requirementsFailure = null;
    await tester.tap(find.byKey(const ValueKey('visa-retry')));
    await tester.pumpAndSettle();
    expect(find.text('Visa required'), findsOneWidget);
    expect(identical(request, repo.lastRequest), isTrue);
  });
  testWidgets('Changed passport does not receive the Angola reference rules', (
    tester,
  ) async {
    final repo = VisaFixture();
    await open(
      tester,
      fixture: repo,
      fromForm: true,
      request: VisaCheckRequest(
        passport: repo.options.passports.firstWhere((c) => c.id == 'IN'),
        destination: repo.options.destinations.firstWhere((c) => c.id == 'AO'),
      ),
    );
    expect(
      find.byKey(const ValueKey('visa-results-unavailable')),
      findsOneWidget,
    );
    expect(find.text('Visa required'), findsNothing);
    expect(find.byKey(const ValueKey('visa-section-health')), findsNothing);
    final contact = find.byKey(const ValueKey('visa-contact-support'));
    await reveal(tester, contact);
    await tester.tap(contact);
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(SupportScreen), findsNothing);
  });
  for (final language in LanguageEnum.values) {
    for (final size in [const Size(280, 653), const Size(568, 320)]) {
      testWidgets(
        'Unavailable Visa route scrolls with large text on $size $language',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          final repo = VisaFixture()
            ..requirements = const VisaRequirementsUnavailable();
          await open(
            tester,
            language: language,
            theme: ThemeMode.dark,
            fixture: repo,
            fromForm: true,
          );
          for (final key in ['visa-contact-support', 'visa-dialog-close']) {
            final action = find.byKey(ValueKey(key));
            await reveal(tester, action);
            expect(action.hitTestable(), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  testWidgets('Unsupported URL schemes never reach the launcher', (
    tester,
  ) async {
    final repo = VisaFixture()
      ..requirements = VisaRequirements(
        title: const VisaText('Example', 'مثال'),
        description: const VisaText('Example', 'مثال'),
        attribution: const VisaText('Example', 'مثال'),
        sections: [
          VisaRequirementSection(
            id: 'visa',
            title: const VisaText('Example', 'مثال'),
            items: [
              VisaRequirementItem(
                id: 'bad',
                icon: VisaRequirementIcon.online,
                title: const VisaText('Example', 'مثال'),
                description: const VisaText('Example', 'مثال'),
                link: Uri.parse('javascript:alert(1)'),
                linkLabel: const VisaText('Example', 'مثال'),
              ),
            ],
          ),
        ],
      );
    final launcher = VisaLauncherFixture();
    await open(tester, fixture: repo, launcher: launcher);
    final link = find.byKey(const ValueKey('visa-link-bad'));
    await reveal(tester, link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(launcher.uri, isNull);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}
