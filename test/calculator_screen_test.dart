import 'dart:async';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_programme.dart';
import 'package:one11_group/features/calculator/domain/repositories/calculator_repository.dart';
import 'package:one11_group/features/calculator/presentation/blocs/calculator_selection/calculator_selection_bloc.dart';
import 'package:one11_group/features/calculator/presentation/screens/calculator_screen.dart';
import 'package:one11_group/features/calculator/presentation/widgets/calculator_programme_card.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/calculator_fixture.dart';
import 'helpers/auth_harness.dart';

class _DelayedCatalogue extends CalculatorFixture {
  final response = Completer<Either<Failure, CalculatorCatalogue>>();
  @override
  Future<Either<Failure, CalculatorCatalogue>> getCatalogue() {
    loads++;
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
  Future<CalculatorFixture> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    CalculatorFixture? fixture,
    ValueChanged<List<CalculatorProgramme>>? onContinue,
    bool settle = true,
  }) async {
    final repo = fixture ?? CalculatorFixture();
    await pumpAuthApp(
      tester,
      route: CalculatorRoute(onContinue: onContinue),
      language: language,
      theme: theme,
      settleRoute: settle,
      afterInjection: () async {
        await getIt.unregister<CalculatorRepository>();
        getIt.registerSingleton<CalculatorRepository>(repo);
      },
    );
    if (settle && repo.failure == null) {
      await tester.runAsync(
        () => Future.wait([
          for (final p in repo.catalogue.programmes)
            precacheImage(
              AssetImage(p.image.path),
              tester.element(find.byType(CalculatorScreen)),
            ),
        ]),
      );
      await tester.pumpAndSettle();
    }
    return repo;
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    for (var i = 0; finder.evaluate().isEmpty && i < 30; i++) {
      scroll.position.jumpTo(
        (scroll.position.pixels + 300).clamp(
          0,
          scroll.position.maxScrollExtent,
        ),
      );
      await tester.pump();
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.3);
    await tester.pumpAndSettle();
  }

  Finder card(String id) => find.byKey(ValueKey('calculator-programme-$id'));
  testWidgets('programme photos stay aligned when a neighbouring title wraps', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(384, 853);
    tester.platformDispatcher.textScaleFactorTestValue = 1.1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester);
    Rect photo(String id) => tester.getRect(
      find.descendant(of: card(id), matching: find.byType(Image)).first,
    );
    expect(
      photo('st-kitts-nevis').top,
      closeTo(photo('antigua-barbuda').top, .1),
    );
    expect(photo('turkiye').top, closeTo(photo('portugal').top, .1));
    expect(
      photo('st-kitts-nevis').height,
      closeTo(photo('antigua-barbuda').height, .1),
    );
  });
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
          testWidgets('Calculator fits $size $language $theme text=$scale', (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.viewPadding = const FakeViewPadding(
              top: 24,
              bottom: 24,
            );
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.view.resetViewPadding();
              tester.view.resetPadding();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            await open(tester, language: language, theme: theme);
            expect(find.byType(CalculatorProgrammeCard), findsNWidgets(4));
            expect(tester.takeException(), isNull);
            final button = find.byKey(const ValueKey('calculator-continue'));
            await reveal(tester, button);
            expect(button.hitTestable(), findsOneWidget);
            final rect = tester.getRect(button);
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(size.width));
            expect(rect.bottom, lessThanOrEqualTo(size.height - 24));
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets('exact programme selection is handed to the next-step callback', (
    tester,
  ) async {
    List<CalculatorProgramme>? selected;
    await open(tester, onContinue: (programme) => selected = programme);
    await reveal(tester, card('antigua-barbuda'));
    await tester.tap(card('antigua-barbuda'));
    await tester.pumpAndSettle();
    final cards = tester
        .widgetList<CalculatorProgrammeCard>(
          find.byType(CalculatorProgrammeCard),
        )
        .where((c) => c.selected)
        .toList();
    expect(cards.map((c) => c.programme.id), [
      'st-kitts-nevis',
      'antigua-barbuda',
    ]);
    final button = find.byKey(const ValueKey('calculator-continue'));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(selected!.map((p) => p.id), ['st-kitts-nevis', 'antigua-barbuda']);
    expect(selected!.last.currency, 'USD');
    expect(selected!.last.minimumInvestment, 230000);
    expect(find.byType(CalculatorScreen), findsOneWidget);
  });
  testWidgets(
    'Select all, exclude one, reselect, clear and continue with one programme',
    (tester) async {
      List<CalculatorProgramme>? chosen;
      await open(tester, onContinue: (value) => chosen = value);
      final all = find.byKey(const ValueKey('calculator-select-all'));
      final button = find.byKey(const ValueKey('calculator-continue'));
      bool? checked() => tester.widget<Checkbox>(find.byType(Checkbox)).value;
      Future<void> tap(Finder target) async {
        await reveal(tester, target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      expect(checked(), isNull);
      await tap(all);
      expect(checked(), isTrue);
      expect(find.text('4 of 4 selected'), findsOneWidget);
      await tap(card('portugal'));
      expect(checked(), isNull);
      await tap(button);
      expect(chosen!.map((p) => p.id), [
        'st-kitts-nevis',
        'antigua-barbuda',
        'turkiye',
      ]);
      await tap(all);
      expect(checked(), isTrue);
      await tap(all);
      expect(checked(), isFalse);
      await reveal(tester, button);
      expect(tester.widget<BaseElevatedButton>(button).onPressed, isNull);
      await tap(card('antigua-barbuda'));
      await tap(button);
      expect(chosen!.single.id, 'antigua-barbuda');
    },
  );
  testWidgets('no default means Continue stays disabled until a selection', (
    tester,
  ) async {
    final repo = CalculatorFixture();
    repo.catalogue = CalculatorCatalogue(
      programmes: repo.catalogue.programmes,
      initialProgrammeId: 'not-in-catalogue',
    );
    await open(tester, fixture: repo);
    final button = find.byKey(const ValueKey('calculator-continue'));
    await reveal(tester, button);
    expect(tester.widget<BaseElevatedButton>(button).onPressed, isNull);
    await reveal(tester, card('turkiye'));
    await tester.tap(card('turkiye'));
    await tester.pumpAndSettle();
    await reveal(tester, button);
    expect(tester.widget<BaseElevatedButton>(button).onPressed, isNotNull);
  });
  testWidgets('empty catalogue cannot continue', (tester) async {
    final repo = CalculatorFixture()
      ..catalogue = CalculatorCatalogue(programmes: []);
    await open(tester, fixture: repo);
    expect(find.byType(CalculatorProgrammeCard), findsNothing);
    final button = find.byKey(const ValueKey('calculator-continue'));
    await reveal(tester, button);
    expect(tester.widget<BaseElevatedButton>(button).onPressed, isNull);
  });
  testWidgets('catalogue failure retries without losing the screen', (
    tester,
  ) async {
    final repo = CalculatorFixture()
      ..failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await open(tester, fixture: repo);
    repo.failure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repo.loads, 2);
    expect(find.byType(CalculatorProgrammeCard), findsNWidgets(4));
  });
  testWidgets('refresh keeps the chosen programme; stale IDs are rejected', (
    tester,
  ) async {
    final repo = await open(tester);
    await reveal(tester, card('portugal'));
    await tester.tap(card('portugal'));
    await tester.pumpAndSettle();
    final bloc = tester
        .element(find.byType(CalculatorProgrammeCard).first)
        .read<CalculatorSelectionBloc>();
    bloc.add(CalculatorProgrammeSelected('not-in-catalogue'));
    await tester.pump();
    expect(bloc.state.data!.selectedIds, {'st-kitts-nevis', 'portugal'});
    bloc.add(CalculatorSelectionRequested());
    await tester.pumpAndSettle();
    expect(bloc.state.data!.selectedIds, {'st-kitts-nevis', 'portugal'});
    repo.failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    bloc.add(CalculatorSelectionRequested());
    await tester.pumpAndSettle();
    expect(bloc.state.data!.selectedIds, {'st-kitts-nevis', 'portugal'});
    expect(find.byType(SnackBar), findsOneWidget);
  });
  testWidgets('returning Back ignores a late catalogue response', (
    tester,
  ) async {
    final repo = _DelayedCatalogue();
    await open(tester, fixture: repo, settle: false);
    await getIt<AppRouter>().maybePopTop();
    await tester.pumpAndSettle();
    repo.response.complete(Right(repo.catalogue));
    await tester.pumpAndSettle();
    expect(find.byType(CalculatorScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Home shortcut opens Calculator and Back preserves Home', (
    tester,
  ) async {
    await pumpAuthApp(tester, route: const HomeRoute());
    final target = find.byKey(const ValueKey('home-shortcut-calculator'));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    for (var i = 0; target.evaluate().isEmpty && i < 30; i++) {
      scroll.position.jumpTo(
        (scroll.position.pixels + 300).clamp(
          0,
          scroll.position.maxScrollExtent,
        ),
      );
      await tester.pump();
    }
    await Scrollable.ensureVisible(tester.element(target), alignment: 0);
    await tester.pumpAndSettle();
    final offset = scroll.position.pixels;
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(find.byType(CalculatorScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('calculator-back')));
    await tester.pumpAndSettle();
    expect(find.byType(CalculatorScreen), findsNothing);
    expect(scroll.position.pixels, offset);
  });
}
