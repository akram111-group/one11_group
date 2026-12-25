import 'dart:async';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/portal_access_guard.dart';
import '../../../../injection.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../home_destination.dart';
import '../widgets/home_bottom_navigation.dart';

/// Keeps each tab mounted independently, including Home's form and request state.
@RoutePage()
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _homeScroll = ScrollController();
  static const _tabs = [
    HomeTab.home,
    HomeTab.services,
    HomeTab.applications,
    HomeTab.appointments,
    HomeTab.account,
  ];

  @override
  void dispose() {
    _homeScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PrimaryScrollController(
    controller: _homeScroll,
    child: AutoTabsRouter(
      homeIndex: 0,
      routes: const [
        HomeOverviewRoute(),
        ServicesRoute(),
        ApplicationsRoute(),
        AppointmentsRoute(),
        AccountRoute(),
      ],
      builder: (context, child) {
        final router = AutoTabsRouter.of(context);
        final viewport = MediaQuery.sizeOf(context);
        final compact =
            viewport.height < 450 && viewport.width > viewport.height;
        final background = router.activeIndex == 0
            ? context.colors.homeBackground
            : context.colors.surface;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppSystemUi.forSurface(background),
          child: Scaffold(
            backgroundColor: background,
            // A short landscape viewport must scroll within the space above the
            // bar so ensureVisible and focus cannot place controls behind it.
            extendBody: !compact,
            body: child,
            bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
                ? null
                : ColoredBox(
                    color: background,
                    child: HomeBottomNavigation(
                      selected: _tabs[router.activeIndex],
                      onSelected: (tab) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        if (tab == HomeTab.appointments) {
                          unawaited(
                            getIt<PortalAccessGuard>().openTab(
                              context,
                              () => router.setActiveIndex(_tabs.indexOf(tab)),
                            ),
                          );
                          return;
                        }
                        if (tab == HomeTab.account) {
                          unawaited(
                            router.navigate(
                              const AccountRoute(
                                children: [AccountOverviewRoute()],
                              ),
                            ),
                          );
                          return;
                        }
                        final index = _tabs.indexOf(tab);
                        if (index == 0 &&
                            router.activeIndex == 0 &&
                            _homeScroll.hasClients) {
                          if (MediaQuery.disableAnimationsOf(context)) {
                            _homeScroll.jumpTo(0);
                          } else {
                            unawaited(
                              _homeScroll.animateTo(
                                0,
                                duration: const Duration(milliseconds: 320),
                                curve: Curves.easeOutCubic,
                              ),
                            );
                          }
                        }
                        router.setActiveIndex(index);
                      },
                    ),
                  ),
          ),
        );
      },
    ),
  );
}
