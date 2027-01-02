import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_applicant.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_household.dart';
import 'package:one11_group/features/calculator/domain/repositories/calculator_repository.dart';
import 'package:one11_group/features/calculator/presentation/blocs/calculator_household/calculator_household_bloc.dart';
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
    ValueChanged<CalculatorEstimateRequest>? onEstimate,
  }) async {
    final repo = fixture ?? CalculatorFixture();
    await pumpAuthApp(
      tester,
      route: CalculatorHouseholdRoute(
        nationalities: repo.applicantOptions.nationalities,
        applicant: CalculatorApplicantDetails(
          programme: repo.catalogue.programmes.first,
          nationality: repo.applicantOptions.nationalities.first,
          age: 38,
        ),
        onEstimate: onEstimate,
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
          testWidgets('Household fits $size $language $theme scale=$scale', (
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
              find.byKey(const ValueKey('calculator-household-total')),
              findsOneWidget,
            );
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
  testWidgets('Family nationality choices stay independent in the draft', (
    tester,
  ) async {
    final fixture = CalculatorFixture();
    final members = CalculatorFamilyMember.values;
    fixture.householdOptions = CalculatorHouseholdOptions(
      maximumCounts: fixture.householdOptions.maximumCounts,
      requiresDetails: true,
      initialDraft: CalculatorHouseholdDraft(
        {for (final member in members) member: 1},
        details: {
          for (final member in members)
            (member, 0): RelativeDetails(
              member,
              age: member == CalculatorFamilyMember.childUnder18 ? 9 : 27,
              childRelation: 'daughter',
            ),
        },
      ),
    );
    CalculatorEstimateRequest? request;
    await open(
      tester,
      fixture: fixture,
      onEstimate: (value) => request = value,
    );
    Future<void> tap(String key) async {
      final target = find.byKey(ValueKey(key));
      await reveal(tester, target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    for (final member in members) {
      final key = 'family-${member.name}-0';
      expect(find.byKey(ValueKey('$key-nationality')), findsNothing);
      await tap('$key-same');
      await tap('$key-nationality');
      await tap('nationality-QA');
    }
    await tap('family-childUnder18-0-same');
    await tap('calculator-continue');
    final relatives = request!.household.members.toList();
    expect(relatives.map((m) => m.nationality?.id), ['QA', null, 'QA', 'QA']);
    expect(relatives[1].sameNationality, isTrue);
    expect(request!.applicant.nationality.id, 'AE');
  });
  testWidgets('Counters update total and exact typed estimate handoff', (
    tester,
  ) async {
    CalculatorEstimateRequest? result;
    await open(tester, onEstimate: (value) => result = value);
    expect(find.text('4 people on this application'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('family-childUnder18-plus')));
    await tester.pumpAndSettle();
    expect(find.text('5 people on this application'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('family-spouse-minus')));
    await tester.pumpAndSettle();
    expect(find.text('4 people on this application'), findsOneWidget);
    final next = find.byKey(const ValueKey('calculator-continue'));
    await reveal(tester, next);
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(result!.household.total, 4);
    expect(result!.household.count(CalculatorFamilyMember.spouse), 0);
    expect(result!.household.count(CalculatorFamilyMember.childUnder18), 3);
    expect(result!.applicant.programme.id, 'st-kitts-nevis');
    expect(result!.applicant.nationality.id, 'AE');
    expect(result!.applicant.age, 38);
  });
  testWidgets('Spouse and both children counters respect their limits', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('family-spouse-plus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('family-parent-minus')));
    await tester.pumpAndSettle();
    expect(find.text('4 people on this application'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('family-parent-plus')));
    await tester.pumpAndSettle();
    expect(find.text('5 people on this application'), findsOneWidget);
    for (final member in ['childUnder18', 'childAdult']) {
      final plus = find.byKey(ValueKey('family-$member-plus'));
      await reveal(tester, plus);
      for (var i = 0; i < 11; i++) {
        await tester.tap(plus);
        await tester.pumpAndSettle();
      }
      expect(
        tester.widget<Text>(find.byKey(ValueKey('family-$member-count'))).data,
        '10',
      );
      expect(tester.widget<InkResponse>(plus).onTap, isNull);
    }
    expect(find.text('23 people on this application'), findsOneWidget);
  });
  testWidgets('Parents stop at four, stop at zero and update the total', (
    tester,
  ) async {
    await open(tester);
    final plus = find.byKey(const ValueKey('family-parent-plus'));
    final minus = find.byKey(const ValueKey('family-parent-minus'));
    final count = find.byKey(const ValueKey('family-parent-count'));
    await reveal(tester, plus);
    for (var i = 0; i < 5; i++) {
      await tester.tap(plus);
      await tester.pumpAndSettle();
    }
    expect(tester.widget<Text>(count).data, '4');
    expect(find.text('8 people on this application'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(minus);
      await tester.pumpAndSettle();
    }
    expect(tester.widget<Text>(count).data, '0');
    expect(find.text('4 people on this application'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('family-spouse-count')))
          .data,
      '1',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('family-childUnder18-count')))
          .data,
      '2',
    );
  });

  test(
    'Restored drafts respect current programme options and survive refresh',
    () async {
      final repo = CalculatorFixture();
      final bloc = CalculatorHouseholdBloc(calculatorRepository: repo);
      bloc.add(
        CalculatorHouseholdRequested(
          'st-kitts-nevis',
          draft: CalculatorHouseholdDraft({
            CalculatorFamilyMember.spouse: 4,
            CalculatorFamilyMember.parent: -2,
          }),
        ),
      );
      await pumpEventQueue();
      expect(bloc.state.data!.draft.count(CalculatorFamilyMember.spouse), 1);
      expect(bloc.state.data!.draft.count(CalculatorFamilyMember.parent), 0);
      bloc.add(
        CalculatorHouseholdCountChanged(CalculatorFamilyMember.spouse, 1),
      );
      await pumpEventQueue();
      expect(bloc.state.data!.draft.total, 2);
      bloc.add(
        CalculatorHouseholdCountChanged(CalculatorFamilyMember.parent, 1),
      );
      await pumpEventQueue();
      expect(bloc.state.data!.draft.total, 3);
      bloc.add(CalculatorHouseholdRequested('st-kitts-nevis'));
      await pumpEventQueue();
      expect(bloc.state.data!.draft.total, 3);
      final counts = bloc.state.data!.draft.counts;
      expect(
        () => counts[CalculatorFamilyMember.parent] = 100,
        throwsUnsupportedError,
      );
      await bloc.close();
    },
  );
}
