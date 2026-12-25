import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/core/utils/app_share_utils.dart';
import 'package:one11_group/core/utils/launcher_utils.dart';
import 'package:one11_group/features/visa/domain/entities/visa_requirements.dart';
import '../integration_test/fixtures/visa_actions_fixture.dart';
import 'package:one11_group/features/visa/domain/entities/visa_selection.dart';
import 'package:one11_group/features/visa/domain/repositories/visa_repository.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/features/services/data/datasources/services_remote_datasource.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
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
  Future<void> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    VisaFixture? fixture,
    HomeBackendFixture? service,
    ValueChanged<VisaCheckRequest>? onApply,
    VisaCheckRequest? request,
    VisaShareFixture? share,
    VisaLauncherFixture? launcher,
    bool settle = true,
  }) async {
    final repo = fixture ?? VisaFixture();
    await pumpAuthApp(
      tester,
      route: VisaRequirementsRoute(
        request:
            request ??
            VisaCheckRequest(
              passport: repo.options.passports.first,
              destination: repo.options.destinations.firstWhere(
                (c) => c.id == 'AO',
              ),
            ),
        onApply: onApply,
      ),
      language: language,
      theme: theme,
      settleRoute: settle,
      afterInjection: () async {
        if (service != null) {
          await getIt.unregister<ServicesRemoteDataSource>();
          getIt.registerSingleton<ServicesRemoteDataSource>(
            ServicesRemoteDataSource(service.dio, service.configuration),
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
  }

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
    'Help opens Visa Application details once and returns to results',
    (tester) async {
      final service = HomeBackendFixture();
      addTearDown(service.close);
      service.adapter.handler = (_) async => HomeFixtureAdapter.json({
        'id': 42,
        'name': 'Visa Application',
        'intro': 'Apply for a visa.',
        'description': 'Choose a destination.',
        'stepsProcedure': 'Check your details.',
      });
      await open(tester, service: service);
      final button = find.byKey(const ValueKey('visa-help-apply'));
      await reveal(tester, button);
      await tester.tap(button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      final request = service.adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/api/services/visa-application');
      expect(request.headers['Authorization'], isNull);
      expect(
        find.byKey(const ValueKey('service-start-application')),
        findsOneWidget,
      );
      await tester.tap(find.byType(BackButton).first);
      await tester.pumpAndSettle();
      expect(button, findsOneWidget);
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
  testWidgets('Requirements retry keeps the selected request', (tester) async {
    final repo = VisaFixture()
      ..requirementsFailure = const ServerFailure(
        errorCode: ServerErrorCode.timeout,
      );
    await open(tester, fixture: repo);
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    final request = repo.lastRequest;
    repo.requirementsFailure = null;
    tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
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
  });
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
