import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_applicant.dart';
import 'package:one11_group/features/calculator/domain/repositories/calculator_repository.dart';
import 'package:one11_group/features/calculator/presentation/blocs/calculator_applicant/calculator_applicant_bloc.dart';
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
    ValueChanged<CalculatorApplicantDetails>? onContinue,
  }) async {
    final repo = fixture ?? CalculatorFixture();
    await pumpAuthApp(
      tester,
      route: CalculatorApplicantRoute(
        programme: repo.catalogue.programmes.first,
        onContinue: onContinue,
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
          testWidgets('Applicant fits $size $language $theme scale=$scale', (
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
            expect(find.text('38'), findsOneWidget);
            expect(tester.takeException(), isNull);
            final button = find.byKey(const ValueKey('calculator-continue'));
            await reveal(tester, button);
            expect(button.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets('Nationality has one accessible label and selected value', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      await open(tester);
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey('calculator-nationality-semantics')),
        ),
        matchesSemantics(
          label: 'Nationality',
          value: 'United Arab Emirates',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.byKey(const ValueKey('calculator-nationality')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nationality-QA')));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(
          find.byKey(const ValueKey('calculator-nationality-semantics')),
        ),
        matchesSemantics(
          label: 'Nationality',
          value: 'Qatar',
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('Nationality and age reach typed programme handoff', (
    tester,
  ) async {
    CalculatorApplicantDetails? result;
    await open(tester, onContinue: (value) => result = value);
    await tester.tap(find.byKey(const ValueKey('calculator-age-plus')));
    await tester.pumpAndSettle();
    expect(find.text('39'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('calculator-nationality')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nationality-QA')));
    await tester.pumpAndSettle();
    expect(find.text('Qatar'), findsOneWidget);
    final button = find.byKey(const ValueKey('calculator-continue'));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(result!.nationality.id, 'QA');
    expect(result!.age, 39);
    expect(result!.programme.id, 'st-kitts-nevis');
  });
  testWidgets('Unknown nationality disables continuation', (tester) async {
    final repo = CalculatorFixture()
      ..applicantOptions = CalculatorApplicantOptions(
        nationalities: const [],
        initialNationalityId: 'missing',
      );
    await open(tester, fixture: repo);
    final button = find.byKey(const ValueKey('calculator-continue'));
    await reveal(tester, button);
    expect(tester.widget<BaseElevatedButton>(button).onPressed, isNull);
  });
  test(
    'Age limits and draft survive reload without using eligibility rules',
    () async {
      final repo = CalculatorFixture();
      repo.applicantOptions = CalculatorApplicantOptions(
        nationalities: repo.applicantOptions.nationalities,
        minimumAge: 20,
        maximumAge: 40,
      );
      final bloc = CalculatorApplicantBloc(calculatorRepository: repo);
      bloc.add(
        CalculatorApplicantRequested(
          'st-kitts-nevis',
          draft: const CalculatorApplicantDraft(nationalityId: 'QA', age: 40),
        ),
      );
      await pumpEventQueue();
      bloc.add(CalculatorApplicantAgeChanged(1));
      await pumpEventQueue();
      expect(bloc.state.data!.draft.age, 40);
      bloc.add(CalculatorApplicantAgeChanged(-1));
      await pumpEventQueue();
      expect(bloc.state.data!.draft.age, 39);
      bloc.add(CalculatorApplicantNationalitySelected('invalid'));
      await pumpEventQueue();
      expect(bloc.state.data!.nationality!.id, 'QA');
      bloc.add(CalculatorApplicantRequested('st-kitts-nevis'));
      await pumpEventQueue();
      expect(bloc.state.data!.draft.age, 39);
      await bloc.close();
    },
  );
}
