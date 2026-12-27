import 'dart:async';
import 'package:dio/dio.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/visa/presentation/widgets/visa_country_selector.dart';
import 'visa_nationality_test.dart' show Adapter;
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/features/visa/domain/entities/visa_selection.dart';
import 'package:one11_group/features/visa/domain/repositories/visa_repository.dart';
import 'package:one11_group/features/visa/presentation/blocs/visa_selection/visa_selection_bloc.dart';
import 'package:one11_group/features/visa/presentation/screens/visa_screen.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/visa_fixture.dart';
import 'helpers/auth_harness.dart';

class _DelayedVisa extends VisaFixture {
  final response = Completer<Either<Failure, VisaOptions>>();
  @override
  Future<Either<Failure, VisaOptions>> getOptions() => response.future;
}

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
    ValueChanged<VisaCheckRequest>? onCheck,
    bool settle = true,
  }) async {
    final repo = fixture ?? VisaFixture();
    await pumpAuthApp(
      tester,
      route: VisaRoute(onCheck: onCheck),
      language: language,
      theme: theme,
      settleRoute: settle,
      afterInjection: () async {
        await getIt.unregister<VisaRepository>();
        getIt.registerSingleton<VisaRepository>(repo);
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

  Future<void> choose(WidgetTester tester, String field, String id) async {
    await tester.tap(find.byKey(ValueKey('visa-$field')));
    await tester.pumpAndSettle();
    final item = find.byKey(ValueKey('visa-choice-$id'));
    if (item.evaluate().isEmpty) {
      final search = find.byKey(const ValueKey('selection-search'));
      await tester.enterText(search, id);
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
    }
    await Scrollable.ensureVisible(tester.element(item));
    await tester.pumpAndSettle();
    await tester.tap(item);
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
          testWidgets('Visa fits $size $language $theme scale=$scale', (
            tester,
          ) async {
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
            final button = find.byKey(const ValueKey('visa-check'));
            await reveal(tester, button);
            expect(button.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets(
    'Figma defaults hand off passport and destination with no residency',
    (tester) async {
      VisaCheckRequest? selected;
      await open(tester, onCheck: (value) => selected = value);
      expect(find.text('United Arab Emirates'), findsOneWidget);
      expect(find.text('Angola'), findsOneWidget);
      expect(find.text('None'), findsOneWidget);
      final button = find.byKey(const ValueKey('visa-check'));
      await reveal(tester, button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(selected!.passport.id, 'AE');
      expect(selected!.destination.id, 'AO');
      expect(selected!.residencyPermit, isNull);
    },
  );
  testWidgets(
    'All selectors update the typed request and residency can be cleared',
    (tester) async {
      VisaCheckRequest? selected;
      await open(tester, onCheck: (value) => selected = value);
      await choose(tester, 'passport', 'IN');
      await choose(tester, 'destination', 'QA');
      await choose(tester, 'residency', 'AE');
      final button = find.byKey(const ValueKey('visa-check'));
      await reveal(tester, button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(selected!.passport.id, 'IN');
      expect(selected!.destination.id, 'QA');
      expect(selected!.residencyPermit!.id, 'AE');
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scroll.position.jumpTo(0);
      await tester.pumpAndSettle();
      await choose(tester, 'residency', 'none');
      await reveal(tester, button);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(selected!.residencyPermit, isNull);
      expect(selected!.passport.id, 'IN');
    },
  );
  testWidgets('Dismissing the residency sheet preserves the selection', (
    tester,
  ) async {
    await open(tester);
    await choose(tester, 'residency', 'AE');
    await tester.tap(find.byKey(const ValueKey('visa-residency')));
    await tester.pumpAndSettle();
    await getIt<AppRouter>().maybePopTop();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('visa-residency')), findsOneWidget);
    expect(find.text('United Arab Emirates'), findsNWidgets(2));
  });
  testWidgets('Missing required options disable Check', (tester) async {
    final repo = VisaFixture()
      ..options = VisaOptions(
        passports: const [],
        destinations: const [],
        residencyPermits: const [],
        initialPassportId: 'missing',
        initialDestinationId: 'missing',
      );
    await open(tester, fixture: repo);
    final button = find.byKey(const ValueKey('visa-check'));
    await reveal(tester, button);
    expect(tester.widget<BaseElevatedButton>(button).onPressed, isNull);
  });
  testWidgets('Load failures retry without losing the page', (tester) async {
    final repo = VisaFixture()
      ..failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await open(tester, fixture: repo);
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    repo.failure = null;
    tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
    await tester.pumpAndSettle();
    expect(find.text('Angola'), findsOneWidget);
  });
  test('Refresh preserves choices and rejects unknown IDs', () async {
    final repo = VisaFixture(),
        bloc = VisaSelectionBloc(visaRepository: VisaFixture());
    bloc.add(VisaSelectionRequested());
    await pumpEventQueue();
    bloc.add(VisaCountrySelected(VisaField.passport, 'IN'));
    await pumpEventQueue();
    bloc.add(VisaCountrySelected(VisaField.destination, 'QA'));
    await pumpEventQueue();
    bloc.add(VisaCountrySelected(VisaField.residency, 'AE'));
    await pumpEventQueue();
    bloc.add(VisaCountrySelected(VisaField.passport, null));
    await pumpEventQueue();
    bloc.add(VisaCountrySelected(VisaField.destination, 'missing'));
    await pumpEventQueue();
    bloc.add(VisaSelectionRequested());
    await pumpEventQueue();
    expect(bloc.state.data!.request!.passport.id, 'IN');
    expect(bloc.state.data!.request!.destination.id, 'QA');
    expect(bloc.state.data!.request!.residencyPermit!.id, 'AE');
    expect(() => repo.options.passports.clear(), throwsUnsupportedError);
    await bloc.close();
  });
  testWidgets('Back ignores a late catalogue response', (tester) async {
    final repo = _DelayedVisa();
    await open(tester, fixture: repo, settle: false);
    await getIt<AppRouter>().maybePopTop();
    await tester.pumpAndSettle();
    repo.response.complete(Right(repo.options));
    await tester.pumpAndSettle();
    expect(find.byType(VisaScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Home Visa shortcut opens the screen and Back returns Home', (
    tester,
  ) async {
    await pumpAuthApp(tester, route: const HomeRoute());
    final target = find.byKey(const ValueKey('home-shortcut-visa'));
    await reveal(tester, target);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    final offset = scroll.position.pixels;
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(find.byType(VisaScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('visa-back')));
    await tester.pumpAndSettle();
    expect(find.byType(VisaScreen), findsNothing);
    expect(scroll.position.pixels, offset);
  });
  testWidgets(
    'injected authenticated selector loads/saves nationality and retains choice on failure',
    (tester) async {
      final adapter = Adapter();
      await pumpAuthApp(
        tester,
        route: VisaRoute(),
        afterInjection: () async {
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'visa-widget-token'),
          );
          getIt<Dio>().httpClientAdapter = adapter;
        },
      );
      String? passport() => tester
          .widget<VisaCountrySelector>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is VisaCountrySelector &&
                  widget.field == VisaField.passport,
            ),
          )
          .country
          ?.id;
      expect(passport(), 'IN');
      await choose(tester, 'passport', 'GB');
      expect(passport(), 'GB');
      expect(adapter.requests.last.data, {'nationality': 'GB'});
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer visa-widget-token',
      );
      expect(find.text('Default passport nationality saved.'), findsOneWidget);
      adapter.status = 422;
      adapter.body = {
        'message': 'Check nationality',
        'errors': {
          'nationality': ['Check nationality'],
        },
      };
      await choose(tester, 'passport', 'AE');
      expect(passport(), 'GB');
      expect(find.text('Check nationality'), findsOneWidget);
      adapter.status = 200;
      adapter.body = null;
      await choose(tester, 'passport', 'AE');
      expect(passport(), 'AE');
      expect(tester.takeException(), isNull);
    },
  );
}
