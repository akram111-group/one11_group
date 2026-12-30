import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/data/models/enum/languages_enum.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/routes/portal_access_guard.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../../community/presentation/blocs/community_browse/community_browse_bloc.dart';
import '../../../community/presentation/widgets/community_sheet.dart';
import '../../../notifications/presentation/blocs/push/push_bloc.dart';
import '../../../notifications/presentation/blocs/unread_count/notification_unread_count_bloc.dart';
import '../../../notifications/presentation/notification_inbox.dart';
import '../../../safety_box/presentation/widgets/safety_box_sheet.dart';
import '../../../settings/presentation/blocs/settings/settings_bloc.dart';
import '../../../suggestion/presentation/widgets/suggestion_sheet.dart';
import '../../domain/entities/home_overview.dart';
import '../blocs/home/home_bloc.dart';
import '../blocs/home_statistics/home_statistics_bloc.dart';
import '../home_destination.dart';
import '../quick_access_startup.dart';
import '../ui-models/home_search_input.dart';
import '../widgets/home_content.dart';
import '../widgets/home_hero_section.dart';

@RoutePage()
class HomeOverviewScreen extends StatelessWidget {
  const HomeOverviewScreen({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider<HomeBloc>(
        create: (context) =>
            context.read<QuickAccessStartup?>()?.take() ?? getIt<HomeBloc>(),
      ),
      BlocProvider(
        create: (_) =>
            getIt<HomeStatisticsBloc>()..add(HomeStatisticsRequested()),
      ),
      BlocProvider(create: (_) => getIt<CommunityBrowseBloc>()),
    ],
    child: BlocListener<HomeBloc, HomeState>(
      listenWhen: (_, state) => state is HomeFailure && state.data != null,
      listener: (context, state) => getIt<NavigationService>().showMessage(
        state.failure!.localizedMessage(context),
      ),
      child: const _HomeView(),
    ),
  );
}

class _HomeView extends StatefulWidget {
  const _HomeView();
  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  late ScrollController _scroll;
  ScrollController? _attachedScroll;
  final _quickAccessKey = GlobalKey();
  bool _communityVisible = true;
  bool _notificationsOpen = false;
  bool _safetyBoxOpen = false;
  bool _suggestionOpen = false;
  bool _communityOpen = false;
  bool _scrolled = false;
  StreamSubscription<AuthStatus>? _authChanges;
  bool _initialized = false;
  @override
  void initState() {
    super.initState();
    _authChanges = getIt<AuthBloc>().stream.listen((status) {
      if (!_initialized || !mounted) return;
      context.read<HomeBloc>().add(HomeReset());
      context.read<HomeBloc>().add(HomeRequested(fresh: true));
      final community = context.read<CommunityBrowseBloc>()
        ..add(CommunityBrowseReset());
      if (status == AuthStatus.authenticated) {
        community.add(CommunityBrowseRequested());
      }
      setState(() => _communityVisible = true);
    });
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    final auth = getIt<AuthBloc>();
    try {
      if (auth.state == AuthStatus.unknown) await auth.restore();
    } on Exception {
      // Public Home remains available when local session restoration fails.
    }
    if (!mounted) return;
    _initialized = true;
    final home = context.read<HomeBloc>();
    if (!home.requestStarted || home.state is HomeFailure) {
      home.add(HomeRequested());
    }
    if (auth.state == AuthStatus.authenticated) {
      context.read<CommunityBrowseBloc>().add(CommunityBrowseRequested());
    }
  }

  bool? _hasJoined(CommunityBrowseState community) {
    if (getIt<AuthBloc>().state != AuthStatus.authenticated) return false;
    if (community is! CommunityBrowseSuccessful) return null;
    return community.data?.hasJoined;
  }

  Future<void> _membership() async {
    final bloc = context.read<CommunityBrowseBloc>();
    final refreshed = bloc.stream
        .where((state) => state is! CommunityBrowseLoading)
        .take(1)
        .drain<void>();
    if (bloc.state is! CommunityBrowseLoading) {
      bloc.add(CommunityBrowseRequested());
    }
    await refreshed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scroll = PrimaryScrollController.of(context);
    if (_attachedScroll != _scroll) {
      _attachedScroll?.removeListener(_updateSystemBars);
      _scroll.addListener(_updateSystemBars);
      _attachedScroll = _scroll;
    }
  }

  void _updateSystemBars() {
    if (!_scroll.hasClients) return;
    // Only the top of the hero has space reserved for system icons. As soon
    // as it scrolls, keep both the hero controls and the search field behind
    // an opaque status bar. Pull-to-refresh still shows the full photograph.
    final scrolled = _scroll.offset > 0;
    if (scrolled != _scrolled) {
      setState(() => _scrolled = scrolled);
    }
  }

  @override
  void dispose() {
    _attachedScroll?.removeListener(_updateSystemBars);
    unawaited(_authChanges?.cancel());
    super.dispose();
  }

  Widget _notificationBell(PushBloc? push) {
    Widget bell({required bool unread}) => HomeHeaderAction(
      buttonKey: const ValueKey('home-notifications'),
      tooltip: context.l10n.account_notifications,
      icon: Assets.icons.svg.home.notifications,
      unread: unread,
      onTap: () => unawaited(_openNotifications(push)),
    );
    if (push == null) return bell(unread: false);
    return BlocBuilder<
      NotificationUnreadCountBloc,
      NotificationUnreadCountState
    >(
      bloc: push.unread,
      buildWhen: (previous, current) =>
          previous.revision != current.revision ||
          ((previous.count ?? 0) > 0) != ((current.count ?? 0) > 0),
      builder: (context, state) => bell(unread: (push.unreadCount ?? 0) > 0),
    );
  }

  Future<void> _openNotifications(PushBloc? push) async {
    if (_notificationsOpen) return;
    _notificationsOpen = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final auth = push?.auth ?? getIt<AuthBloc>();
      if (auth.state == AuthStatus.unknown) await auth.restore();
      if (!mounted) return;
      if (auth.state != AuthStatus.authenticated) {
        final router = context.router.root;
        await router.push(
          SignInRoute(
            onAuthenticated: () {
              router.maybePop();
            },
          ),
        );
      }
      if (!mounted || auth.state != AuthStatus.authenticated) return;
      if (push == null) {
        getIt<NavigationService>().showMessage(context.l10n.push_unavailable);
        return;
      }
      await NotificationInbox.show(context, push);
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          context.l10n.something_went_wrong_message,
        );
      }
    } finally {
      _notificationsOpen = false;
    }
  }

  Future<void> _openSafetyBox() async {
    if (_safetyBoxOpen) return;
    _safetyBoxOpen = true;
    try {
      final auth = getIt<AuthBloc>();
      if (auth.state == AuthStatus.unknown) await auth.restore();
      if (!mounted) return;
      if (auth.state != AuthStatus.authenticated) {
        final choice = await SafetyBoxSheet.show(context);
        if (!mounted || choice == null) return;
        final router = context.router.root;
        void onAuthenticated() {
          router.popUntilRouteWithName(HomeRoute.name);
        }

        await router.push(
          choice == SafetyBoxAction.signIn
              ? SignInRoute(onAuthenticated: onAuthenticated)
              : CreateAccountRoute(onAuthenticated: onAuthenticated),
        );
        if (!mounted || auth.state != AuthStatus.authenticated) return;
      }
      await context.router.root.push(const SaveBoxRoute());
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          const CacheFailure().localizedMessage(context),
        );
      }
    } finally {
      _safetyBoxOpen = false;
    }
  }

  Future<void> _openSuggestion() async {
    if (_suggestionOpen) return;
    _suggestionOpen = true;
    try {
      await SuggestionSheet.show(context);
    } finally {
      _suggestionOpen = false;
    }
  }

  Future<void> _openCommunity() async {
    if (_communityOpen) return;
    _communityOpen = true;
    try {
      final auth = getIt<AuthBloc>();
      if (auth.state == AuthStatus.authenticated &&
          context.read<CommunityBrowseBloc>().state is CommunityBrowseFailure) {
        await _membership();
        return;
      }
      if (auth.state != AuthStatus.authenticated) {
        final router = context.router.root;
        await router.push(
          SignInRoute(
            onAuthenticated: () {
              router.maybePop();
            },
          ),
        );
        if (!mounted || auth.state != AuthStatus.authenticated) return;
      }
      await _membership();
      if (!mounted) return;
      final state = context.read<CommunityBrowseBloc>().state;
      if (state.failure != null) {
        getIt<NavigationService>().showMessage(
          state.failure!.localizedMessage(context),
        );
        return;
      }
      if (auth.state != AuthStatus.authenticated || state.data == null) return;
      if (state.data!.hasJoined) {
        await context.router.root.push(const CommunityBrowserRoute());
        if (mounted && auth.state == AuthStatus.authenticated) {
          await _membership();
        }
      } else if (await CommunitySheet.show(context) && mounted) {
        await _membership();
      }
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          const CacheFailure().localizedMessage(context),
        );
      }
    } finally {
      _communityOpen = false;
    }
  }

  void _navigate(HomeDestination destination) {
    FocusManager.instance.primaryFocus?.unfocus();
    final tab = switch (destination) {
      HomeDestination.services => const ServicesRoute(),
      HomeDestination.applications => const ApplicationsRoute(),
      HomeDestination.appointments ||
      HomeDestination.calendar => const AppointmentsRoute(),
      HomeDestination.account => const AccountRoute(),
      _ => null,
    };
    if (tab != null) {
      if (tab is AppointmentsRoute) {
        unawaited(
          getIt<PortalAccessGuard>().openTab(context, () {
            AutoTabsRouter.of(context).navigate(tab);
          }),
        );
      } else {
        AutoTabsRouter.of(context).navigate(tab);
      }
    } else if (destination == HomeDestination.safetyBox) {
      unawaited(_openSafetyBox());
    } else if (destination == HomeDestination.suggestion) {
      unawaited(_openSuggestion());
    } else if (destination == HomeDestination.community) {
      unawaited(_openCommunity());
    } else if (destination == HomeDestination.chat) {
      getIt<NavigationService>().showMessage(
        context.l10n.home_chat_unavailable,
      );
    } else if (destination == HomeDestination.news) {
      context.router.root.push(const NewsRoute());
    } else if (destination == HomeDestination.support) {
      context.router.root.push(SupportRoute());
    } else if (destination == HomeDestination.visa) {
      context.router.root.push(VisaRoute());
    } else if (destination == HomeDestination.calculator) {
      context.router.root.push(CalculatorRoute());
    } else if (destination == HomeDestination.signIn) {
      if (getIt<AuthBloc>().state == AuthStatus.authenticated) {
        AutoTabsRouter.of(context).navigate(const AccountRoute());
      } else {
        context.router.root.push(SignInRoute());
      }
    } else {
      getIt<NavigationService>().showMessage(
        context.l10n.page_unavailable_message,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = getIt<SettingsBloc>();
    final push = getIt.isRegistered<PushBloc>() ? getIt<PushBloc>() : null;
    final overview =
        context.select((HomeBloc bloc) => bloc.state.data) ??
        HomeOverview.marketing;
    final overlay = !_scrolled || context.theme.brightness == Brightness.dark
        ? SystemUiOverlayStyle.light
        : SystemUiOverlayStyle.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        statusBarColor: context.colors.blackAlpha0,
        systemNavigationBarColor: context.colors.homeBackground,
        systemNavigationBarIconBrightness:
            context.theme.brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: HomeSearchInputFormBuilder(
        model: const HomeSearchInput(),
        builder: (context, form, child) => SafeArea(
          top: false,
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: RefreshIndicator(
                onRefresh: () async {
                  final bloc = context.read<HomeBloc>();
                  final refreshed = bloc.stream
                      .where((state) => state is! HomeLoading)
                      .take(1)
                      .drain<void>();
                  final stats = context.read<HomeStatisticsBloc>();
                  final statsRefreshed = stats.stream
                      .where(
                        (s) =>
                            s is HomeStatisticsSuccessful ||
                            s is HomeStatisticsFailure,
                      )
                      .take(1)
                      .drain<void>();
                  stats.add(HomeStatisticsRequested());
                  bloc.add(HomeRequested(fresh: true));
                  await Future.wait([
                    refreshed,
                    statsRefreshed,
                    if (getIt<AuthBloc>().state == AuthStatus.authenticated)
                      _membership(),
                  ]);
                },
                child: Scrollbar(
                  controller: _scroll,
                  child: CustomScrollView(
                    controller: _scroll,
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    physics: switch (context.theme.platform) {
                      TargetPlatform.iOS ||
                      TargetPlatform.macOS => const BouncingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                      _ => const ClampingScrollPhysics(
                        parent: AlwaysScrollableScrollPhysics(),
                      ),
                    },
                    slivers: [
                      // Reserve the inset in the viewport so ensureVisible,
                      // keyboard focus and accessibility scroll below it.
                      PinnedHeaderSliver(
                        child: SizedBox(
                          height: MediaQuery.viewPaddingOf(context).top,
                          child: _scrolled
                              ? ColoredBox(
                                  key: const ValueKey(
                                    'home-status-bar-background',
                                  ),
                                  color: context.colors.homeBackground,
                                )
                              : null,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: BlocBuilder<AuthBloc, AuthStatus>(
                          bloc: getIt<AuthBloc>(),
                          builder: (context, authStatus) => HomeHeroSection(
                            authenticated:
                                authStatus == AuthStatus.authenticated,
                            scrollController: _scroll,
                            onServices: () =>
                                _navigate(HomeDestination.services),
                            onSignIn: () => _navigate(HomeDestination.signIn),
                            notificationAction: _notificationBell(push),
                            onSafetyBox: () =>
                                _navigate(HomeDestination.safetyBox),
                            onTheme: () => settings.add(
                              SettingsThemeChanged(
                                context.theme.brightness == Brightness.light
                                    ? ThemeMode.dark
                                    : ThemeMode.light,
                              ),
                            ),
                            onLanguage: () => settings.add(
                              SettingsLanguageChanged(
                                settings.language == LanguageEnum.english
                                    ? LanguageEnum.arabic
                                    : LanguageEnum.english,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child:
                            BlocBuilder<
                              CommunityBrowseBloc,
                              CommunityBrowseState
                            >(
                              builder: (context, community) => HomeContent(
                                key: ValueKey(getIt<AuthBloc>().revision),
                                overview: overview,
                                form: form,
                                quickAccessKey: _quickAccessKey,
                                communityVisible: _communityVisible,
                                communityJoined: _hasJoined(community),
                                communityLoading:
                                    community is CommunityBrowseLoading,
                                onDismissCommunity: () =>
                                    setState(() => _communityVisible = false),
                                onNavigate: _navigate,
                              ),
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
