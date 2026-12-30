import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/appointments/data/services/appointments_clock.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:one11_group/features/appointments/presentation/blocs/appointments/appointments_bloc.dart';
import 'package:one11_group/features/appointments/presentation/widgets/appointment_item.dart';
import 'package:one11_group/features/appointments/presentation/widgets/appointments_view_tabs.dart';
import 'package:one11_group/features/home/presentation/widgets/home_bottom_navigation.dart';
import 'package:one11_group/features/home/presentation/home_destination.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/appointments_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<AppointmentsFixture> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    bool guest = false,
    AppointmentsFixture? fixture,
    AppointmentsFixtureClock? clock,
  }) async {
    final repo = fixture ?? AppointmentsFixture();
    await pumpAuthApp(
      tester,
      route: const HomeRoute(children: [AppointmentsRoute()]),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<AppointmentsRepository>();
        getIt.registerSingleton<AppointmentsRepository>(repo);
        await getIt.unregister<AppointmentsClock>();
        getIt.registerSingleton<AppointmentsClock>(
          clock ?? AppointmentsFixtureClock(),
        );
        if (!guest) {
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'appointments-test-only'),
          );
        }
      },
    );
    return repo;
  }

  Finder vertical(bool list) => find
      .descendant(
        of: find.byKey(
          PageStorageKey(
            list ? 'appointments-list-scroll' : 'appointments-scroll',
          ),
        ),
        matching: find.byType(Scrollable),
      )
      .first;
  Future<void> top(WidgetTester tester, {bool list = false}) async {
    tester.state<ScrollableState>(vertical(list)).position.jumpTo(0);
    await tester.pumpAndSettle();
  }

  Future<void> end(WidgetTester tester, {bool list = false}) async {
    final position = tester.state<ScrollableState>(vertical(list)).position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
  }

  Future<void> mode(WidgetTester tester, bool list) async {
    final current = find
        .byKey(const PageStorageKey('appointments-list-scroll'))
        .evaluate()
        .isNotEmpty;
    await top(tester, list: current);
    final target = find.byKey(
      ValueKey(list ? 'appointments-list-tab' : 'appointments-calendar-tab'),
    );
    final position = tester.state<ScrollableState>(vertical(current)).position;
    for (
      var attempt = 0;
      target.evaluate().isEmpty && attempt < 40;
      attempt++
    ) {
      position.jumpTo(
        (position.pixels + 80).clamp(0, position.maxScrollExtent),
      );
      await tester.pumpAndSettle();
    }
    await Scrollable.ensureVisible(tester.element(target));
    await tester.pumpAndSettle();
    expect(target.hitTestable(), findsOneWidget);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  AppointmentsBloc bloc(WidgetTester tester) => tester
      .element(find.byType(AppointmentsViewTabs))
      .read<AppointmentsBloc>();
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
          for (final list in [false, true]) {
            testWidgets(
              'Appointments ${list ? 'List' : 'Calendar'} $size $language $theme text=$scale',
              (tester) async {
                tester.view.devicePixelRatio = 1;
                tester.view.physicalSize = size;
                tester.view.padding = const FakeViewPadding(
                  top: 24,
                  bottom: 24,
                );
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
                if (list) await mode(tester, true);
                expect(
                  tester
                      .widget<HomeBottomNavigation>(
                        find.byType(HomeBottomNavigation),
                      )
                      .selected,
                  HomeTab.appointments,
                );
                expect(tester.takeException(), isNull);
                await end(tester, list: list);
                final last = find.byKey(
                  ValueKey(
                    list
                        ? 'appointment-item-design-attestation'
                        : 'appointment-item-design-wealth-review',
                  ),
                );
                expect(last, findsOneWidget);
                final rect = tester.getRect(last),
                    bar = tester.getRect(
                      find.byKey(const ValueKey('home-navigation-bar')),
                    );
                expect(rect.bottom, lessThanOrEqualTo(bar.top + .5));
                expect(
                  rect.overlaps(Rect.fromLTRB(0, 24, size.width, bar.top)),
                  isTrue,
                );
                expect(tester.takeException(), isNull);
              },
            );
          }
        }
      }
    }
  }
  testWidgets('Figma date selection, event days and rendered typography', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await open(tester);
    expect(find.text('October 2026'), findsOneWidget);
    expect(find.text('Fri 30 Oct'), findsOneWidget);
    expect(find.byKey(const ValueKey('appointments-dot-12')), findsOneWidget);
    expect(find.byKey(const ValueKey('appointments-dot-30')), findsOneWidget);
    void font(String label, double size, FontWeight weight) {
      final style = tester.widget<Text>(find.text(label).first).style!;
      expect(style.fontFamily, 'Poppins');
      expect(style.fontSize, closeTo(size, .01));
      expect(style.fontWeight, weight);
    }

    font('Appointments', 26, FontWeight.w700);
    font('Calendar', 13.5, FontWeight.w600);
    font('October 2026', 15, FontWeight.w700);
    font('Private wealth review', 14.5, FontWeight.w600);
    final day = find.byKey(const ValueKey('appointments-day-12'));
    await Scrollable.ensureVisible(tester.element(day));
    await tester.pumpAndSettle();
    await tester.tap(day);
    await tester.pumpAndSettle();
    expect(bloc(tester).state.selectedDay.day, 12);
    expect(find.text('CBI consultation'), findsOneWidget);
    await top(tester);
    await tester.tap(find.byKey(const ValueKey('appointments-next-month')));
    await tester.pumpAndSettle();
    expect(find.text('November 2026'), findsOneWidget);
    expect(bloc(tester).state.selectedDay.day, 12);
    expect(find.text('Biometrics appointment'), findsOneWidget);
  });
  testWidgets('Calendar handles four and six week months and leap February', (
    tester,
  ) async {
    await open(
      tester,
      clock: AppointmentsFixtureClock()..date = DateTime(2028, 2, 20),
    );
    expect(find.byKey(const ValueKey('appointments-day-29')), findsOneWidget);
    expect(find.byKey(const ValueKey('appointments-day-30')), findsNothing);
    bloc(tester).add(AppointmentsMonthChanged(-23));
    await tester.pumpAndSettle();
    expect(find.text('March 2026'), findsOneWidget);
    expect(find.byKey(const ValueKey('appointments-day-31')), findsOneWidget);
    final one = tester.getRect(
          find.byKey(const ValueKey('appointments-day-1')),
        ),
        last = tester.getRect(
          find.byKey(const ValueKey('appointments-day-31')),
        );
    expect(last.top - one.top, greaterThan(240));
    bloc(tester).add(AppointmentsMonthChanged(-61));
    await tester.pumpAndSettle();
    expect(find.text('February 2021'), findsOneWidget);
    expect(find.byKey(const ValueKey('appointments-day-28')), findsOneWidget);
    expect(find.byKey(const ValueKey('appointments-day-29')), findsNothing);
  });
  testWidgets(
    'List hides empty groups as appointments move into the past and clear',
    (tester) async {
      final clock = AppointmentsFixtureClock();
      final repo = AppointmentsFixture();
      repo.listItems = [repo.content.wealthReview];
      await open(tester, fixture: repo, clock: clock);
      await mode(tester, true);
      final upcoming = find.byKey(
        const ValueKey('appointments-upcoming-group'),
      );
      final past = find.byKey(const ValueKey('appointments-past-group'));
      expect(upcoming, findsOneWidget);
      expect(find.text('Past'), findsNothing);
      expect(past, findsNothing);
      final firstTop = tester.getTopLeft(upcoming).dy;

      clock.date = DateTime.utc(2026, 11, 1);
      bloc(tester).add(AppointmentsTodayUpdated());
      await tester.pumpAndSettle();
      expect(find.text('Upcoming'), findsNothing);
      expect(upcoming, findsNothing);
      expect(past, findsOneWidget);
      expect(tester.getTopLeft(past).dy, firstTop);

      repo.listItems = [];
      bloc(tester).add(AppointmentsListRequested(refresh: true));
      await tester.pumpAndSettle();
      expect(upcoming, findsNothing);
      expect(past, findsNothing);
      expect(find.text('No appointments yet.'), findsOneWidget);
      expect(find.byKey(const ValueKey('appointments-book')), findsOneWidget);
    },
  );

  testWidgets(
    'List groups and dates match the source and selection survives view switches',
    (tester) async {
      final repo = await open(tester);
      await mode(tester, true);
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('Past'), findsOneWidget);
      final upcoming = find.byKey(
            const ValueKey('appointments-upcoming-group'),
          ),
          past = find.byKey(const ValueKey('appointments-past-group'));
      expect(
        find.descendant(of: upcoming, matching: find.byType(AppointmentItem)),
        findsNWidgets(3),
      );
      expect(
        find.descendant(of: past, matching: find.byType(AppointmentItem)),
        findsNWidgets(2),
      );
      expect(find.text('SEPT'), findsOneWidget);
      await mode(tester, false);
      expect(bloc(tester).state.selectedDay.day, 30);
      bloc(tester).add(AppointmentsDaySelected(DateTime.utc(2026, 10, 12)));
      await tester.pumpAndSettle();
      await mode(tester, true);
      await mode(tester, false);
      expect(bloc(tester).state.selectedDay.day, 12);
      expect(repo.listCalls, 1);
    },
  );
  testWidgets('Guest fetches nothing, and sign-out clears both views', (
    tester,
  ) async {
    final repo = await open(tester, guest: true);
    await mode(tester, true);
    expect(repo.monthCalls, 0);
    expect(repo.dayCalls, 0);
    expect(repo.listCalls, 0);
    expect(find.byKey(const ValueKey('appointments-sign-in')), findsOneWidget);
    await getIt<AuthBloc>().signIn(
      const SessionTokens(accessToken: 'appointments-test-only'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Private wealth review'), findsOneWidget);
    expect(
      tester
          .widget<AppointmentsViewTabs>(find.byType(AppointmentsViewTabs))
          .listView,
      isTrue,
    );
    await getIt<AuthBloc>().signOut();
    await tester.pumpAndSettle();
    expect(find.byType(AppointmentItem), findsNothing);
    expect(find.byKey(const ValueKey('appointments-sign-in')), findsOneWidget);
  });
  testWidgets(
    'Errors retry and failed list refresh keeps visible appointments',
    (tester) async {
      final repo = AppointmentsFixture()
        ..monthFailure = const ServerFailure(
          errorCode: ServerErrorCode.timeout,
        );
      await open(tester, fixture: repo);
      expect(find.byType(BaseErrorWidget), findsOneWidget);
      expect(
        find.byKey(const ValueKey('appointments-selected-date')),
        findsNothing,
      );
      void expectCenteredError(bool list) {
        final viewport = tester.getRect(vertical(list));
        final tabs = tester.getRect(
          find.byKey(const ValueKey('appointments-calendar-tab')),
        );
        final content = find
            .descendant(
              of: find.byType(BaseErrorWidget),
              matching: find.byType(Column),
            )
            .first;
        final center = tester.getCenter(content);
        expect(center.dx, closeTo(viewport.center.dx, 1));
        expect(center.dy, closeTo((tabs.bottom + viewport.bottom) / 2, 5));
      }

      expectCenteredError(false);
      repo.monthFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      bloc(tester).add(AppointmentsDaySelected(DateTime.utc(2026, 10, 30)));
      await tester.pumpAndSettle();
      expect(find.text('Private wealth review'), findsOneWidget);
      repo.listFailure = const ServerFailure(
        errorCode: ServerErrorCode.timeout,
      );
      await mode(tester, true);
      expect(find.byType(BaseErrorWidget), findsOneWidget);
      expectCenteredError(true);
      repo.listFailure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      repo.listFailure = const ServerFailure(
        errorCode: ServerErrorCode.timeout,
      );
      bloc(tester).add(AppointmentsListRequested(refresh: true));
      await tester.pumpAndSettle();
      expect(find.text('Private wealth review'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Calendar retry stays reachable on a short Arabic screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(568, 320);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final repo = AppointmentsFixture()
      ..monthFailure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await open(tester, language: LanguageEnum.arabic, fixture: repo);
    await end(tester);
    final retry = find.descendant(
      of: find.byType(BaseErrorWidget),
      matching: find.byType(ElevatedButton),
    );
    expect(retry.hitTestable(), findsOneWidget);
    repo.monthFailure = null;
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.byType(BaseErrorWidget), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Selected day, List mode and scroll survive Home tab changes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await open(tester);
    await mode(tester, true);
    await end(tester, list: true);
    final offset = tester
        .state<ScrollableState>(vertical(true))
        .position
        .pixels;
    await tester.tap(find.byKey(const ValueKey('home-nav-home')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('home-nav-appointments')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const PageStorageKey('appointments-list-scroll')),
      findsOneWidget,
    );
    expect(
      tester.state<ScrollableState>(vertical(true)).position.pixels,
      offset,
    );
  });
}
