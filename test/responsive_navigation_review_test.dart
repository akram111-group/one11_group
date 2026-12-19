import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/appointments/data/services/appointments_clock.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:one11_group/features/home/presentation/home_destination.dart';
import 'package:one11_group/features/home/presentation/widgets/home_bottom_navigation.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/account_fixture.dart';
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

  // Resize the same mounted app, including retained scroll and tab state.
  // Separate fresh-screen tests cannot detect failures caused by rotation.
  const viewports = [
    Size(360, 640),
    Size(640, 360),
    Size(412, 915),
    Size(915, 412),
    Size(768, 1024),
    Size(1024, 768),
    Size(430, 932),
  ];
  for (final language in LanguageEnum.values) {
    for (final scale in [1.1, 2.0]) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'retained tabs rotate with safe areas $language $theme text=$scale',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = viewports.first;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
              tester.view.resetPadding();
              tester.view.resetViewPadding();
              tester.view.resetViewInsets();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            await pumpAuthApp(
              tester,
              route: const HomeRoute(),
              language: language,
              theme: theme,
              afterInjection: () async {
                await AccountDesignFixture.install();
                await getIt.unregister<AppointmentsRepository>();
                getIt.registerSingleton<AppointmentsRepository>(
                  AppointmentsFixture(),
                );
                await getIt.unregister<AppointmentsClock>();
                getIt.registerSingleton<AppointmentsClock>(
                  AppointmentsFixtureClock(),
                );
                await getIt<AuthCubit>().signIn(
                  const SessionTokens(accessToken: 'responsive-review-only'),
                );
              },
            );
            for (final viewport in viewports) {
              final landscape = viewport.width > viewport.height;
              final insets = landscape
                  ? const FakeViewPadding(left: 44, right: 44, bottom: 21)
                  : const FakeViewPadding(top: 59, bottom: 34);
              tester.view.physicalSize = viewport;
              tester.view.padding = insets;
              tester.view.viewPadding = insets;
              await tester.pumpAndSettle();
              for (final tab in [
                HomeTab.home,
                HomeTab.services,
                HomeTab.applications,
                HomeTab.appointments,
                HomeTab.account,
              ]) {
                final button = find.byKey(ValueKey('home-nav-${tab.name}'));
                await tester.tap(button);
                await tester.pumpAndSettle();
                expect(
                  tester.takeException(),
                  isNull,
                  reason: '$viewport $tab',
                );
                final navigation = find.byType(HomeBottomNavigation);
                expect(
                  tester.widget<HomeBottomNavigation>(navigation).selected,
                  tab,
                );
                final bar = tester.getRect(
                  find.byKey(const ValueKey('home-navigation-bar')),
                );
                expect(bar.left, greaterThanOrEqualTo(insets.left));
                expect(
                  bar.right,
                  lessThanOrEqualTo(viewport.width - insets.right),
                );
                expect(
                  bar.bottom,
                  lessThanOrEqualTo(viewport.height - insets.bottom),
                );
                final services = tester.getRect(
                  find.byKey(const ValueKey('home-nav-services')),
                );
                expect(services.center.dx, closeTo(viewport.width / 2, .5));
                for (final item
                    in find
                        .descendant(of: navigation, matching: find.byType(Text))
                        .evaluate()) {
                  final label = tester.getRect(find.byWidget(item.widget));
                  expect(bar.inflate(.5).contains(label.topLeft), isTrue);
                  expect(bar.inflate(.5).contains(label.bottomRight), isTrue);
                }
                // Scrolled tabs remain mounted while the viewport changes.
                for (final element in find.byType(Scrollable).evaluate()) {
                  final state = element as StatefulElement;
                  final scrollable = state.state as ScrollableState;
                  if (scrollable.axisDirection == AxisDirection.down) {
                    scrollable.position.jumpTo(
                      scrollable.position.maxScrollExtent,
                    );
                  }
                }
                await tester.pumpAndSettle();
                expect(
                  tester.takeException(),
                  isNull,
                  reason: 'scrolled $viewport $tab',
                );
              }
              tester.view.viewInsets = FakeViewPadding(
                bottom: landscape ? 160 : 280,
              );
              await tester.pumpAndSettle();
              expect(find.byType(HomeBottomNavigation), findsNothing);
              expect(tester.takeException(), isNull);
              tester.view.resetViewInsets();
              await tester.pumpAndSettle();
              expect(find.byType(HomeBottomNavigation), findsOneWidget);
            }
          },
        );
      }
    }
  }
}
