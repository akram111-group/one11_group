import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_applicant.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_household.dart';
import 'package:one11_group/features/calculator/domain/repositories/calculator_repository.dart';
import 'package:one11_group/features/calculator/presentation/blocs/calculator_estimate/calculator_estimate_bloc.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_estimate.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/calculator_fixture.dart';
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
    CalculatorFixture? fixture,
    ValueChanged<CalculatorEstimateRequest>? onConsultation,
    CalculatorEstimateRequest? request,
  }) async {
    final repo = fixture ?? CalculatorFixture();
    await pumpAuthApp(
      tester,
      route: CalculatorResultRoute(
        request:
            request ??
            CalculatorEstimateRequest(
              applicant: CalculatorApplicantDetails(
                programme: repo.catalogue.programmes.first,
                nationality: repo.applicantOptions.nationalities.first,
                age: 38,
              ),
              household: repo.householdOptions.initialDraft,
            ),
        onConsultation: onConsultation,
      ),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<CalculatorRepository>();
        getIt.registerSingleton<CalculatorRepository>(repo);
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
          testWidgets('Estimate fits $size $language $theme scale=$scale', (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            await open(tester, language: language, theme: theme);
            expect(
              find.byKey(const ValueKey('calculator-estimate-total')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
            final button = find.byKey(
              const ValueKey('calculator-consultation'),
            );
            await reveal(tester, button);
            expect(button.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets(
    'server options change the total and breakdown without another request',
    (tester) async {
      final fixture = CalculatorFixture()
        ..estimateOutcome = ProgrammeQuote([
          const ProgrammeCost('Contribution', 'مساهمة', r'$122,500.00', [
            'Stage 1: Mandatory Fees',
            r'Application fee: $1,000.00',
          ], []),
          const ProgrammeCost('Real estate', 'عقار', r'$250,000.00', [
            'Property investment',
          ], []),
        ]);
      await open(tester, fixture: fixture);
      expect(find.text(r'$122,500.00'), findsOneWidget);
      expect(find.text(r'$1,000.00'), findsOneWidget);
      expect(find.textContaining('months'), findsNothing);
      final option = find.byKey(const ValueKey('calculator-cost-option'));
      await reveal(tester, option);
      await tester.tap(option);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Real estate').last);
      await tester.pumpAndSettle();
      expect(find.text(r'$250,000.00'), findsOneWidget);
      expect(find.text('Property investment'), findsOneWidget);
      expect(find.text(r'$122,500.00'), findsNothing);
      expect(find.text('Application fee'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('consultation opens Appointments without creating a booking', (
    tester,
  ) async {
    await open(tester);
    final button = find.byKey(const ValueKey('calculator-consultation'));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().topRoute.name, AppointmentsRoute.name);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Figma amounts render and consultation receives exact input', (
    tester,
  ) async {
    final fixture = CalculatorFixture();
    CalculatorEstimateRequest? selected;
    await open(
      tester,
      fixture: fixture,
      onConsultation: (request) => selected = request,
    );
    expect(find.text(r'$372,500'), findsOneWidget);
    expect(find.text(r'$250,000'), findsOneWidget);
    expect(find.text(r'$75,000'), findsOneWidget);
    expect(find.text(r'$47,500'), findsOneWidget);
    final button = find.byKey(const ValueKey('calculator-consultation'));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(identical(selected, fixture.lastEstimateRequest), isTrue);
    expect(selected!.household.total, 4);
    expect(selected!.applicant.age, 38);
  });
  testWidgets('Different family input never reuses the reference price', (
    tester,
  ) async {
    final repo = CalculatorFixture();
    final request = CalculatorEstimateRequest(
      applicant: CalculatorApplicantDetails(
        programme: repo.catalogue.programmes.first,
        nationality: repo.applicantOptions.nationalities.first,
        age: 38,
      ),
      household: CalculatorHouseholdDraft({CalculatorFamilyMember.parent: 1}),
    );
    await open(tester, fixture: repo, request: request);
    expect(
      find.byKey(const ValueKey('calculator-estimate-unavailable')),
      findsOneWidget,
    );
    expect(find.text(r'$372,500'), findsNothing);
  });
  testWidgets('Failed estimate can retry with the same request', (
    tester,
  ) async {
    final repo = CalculatorFixture()
      ..estimateFailure = const ServerFailure(
        errorCode: ServerErrorCode.serviceUnavailable,
      );
    await open(tester, fixture: repo);
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    repo.estimateFailure = null;
    final error = tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget));
    error.onRetry!();
    await tester.pumpAndSettle();
    expect(find.text(r'$372,500'), findsOneWidget);
  });
  testWidgets('Start over opens a fresh programme selection', (tester) async {
    await open(tester);
    final restart = find.byKey(const ValueKey('calculator-restart'));
    await reveal(tester, restart);
    await tester.tap(restart);
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, CalculatorRoute.name);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('calculator-estimate-total')),
      findsNothing,
    );
  });
  testWidgets('Close exits the entire calculator', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('calculator-result-close')));
    await tester.pumpAndSettle();
    expect(getIt<AppRouter>().current.name, isNot(CalculatorResultRoute.name));
  });
  test('Changed programme or applicant never returns Figma pricing', () async {
    final repo = CalculatorFixture();
    final bloc = CalculatorEstimateBloc(calculatorRepository: repo);
    for (final programme in repo.catalogue.programmes.skip(1)) {
      bloc.add(
        CalculatorEstimateRequested(
          CalculatorEstimateRequest(
            applicant: CalculatorApplicantDetails(
              programme: programme,
              nationality: repo.applicantOptions.nationalities.first,
              age: 38,
            ),
            household: repo.householdOptions.initialDraft,
          ),
        ),
      );
      await pumpEventQueue();
      expect(bloc.state.data, isA<CalculatorEstimateUnavailable>());
    }
    bloc.add(
      CalculatorEstimateRequested(
        CalculatorEstimateRequest(
          applicant: CalculatorApplicantDetails(
            programme: repo.catalogue.programmes.first,
            nationality: repo.applicantOptions.nationalities.first,
            age: 39,
          ),
          household: repo.householdOptions.initialDraft,
        ),
      ),
    );
    await pumpEventQueue();
    expect(bloc.state.data, isA<CalculatorEstimateUnavailable>());
    expect(bloc.state, isA<CalculatorEstimateSuccessful>());
    await bloc.close();
  });
}
