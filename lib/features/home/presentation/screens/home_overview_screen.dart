import 'dart:async';
import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/data/models/enum/languages_enum.dart';
import '../../../../core/data/utils/app_settings.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/routes/portal_access_guard.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/home_overview.dart';
import '../../../notifications/presentation/notification_inbox.dart';
import '../../../notifications/presentation/push_controller.dart';
import '../../../safety_box/presentation/widgets/safety_box_sheet.dart';
import '../blocs/home_cubit.dart';
import '../../../community/presentation/blocs/community_browse_cubit.dart';
import '../../../community/domain/entities/community_overview.dart';
import '../../../suggestion/presentation/widgets/suggestion_sheet.dart';
import '../../../community/presentation/widgets/community_sheet.dart';
import '../home_destination.dart';
import '../ui-models/home_search_input.dart';
import '../widgets/home_content.dart';
import '../widgets/home_hero_section.dart';

@RoutePage()
class HomeOverviewScreen extends StatelessWidget {
  const HomeOverviewScreen({super.key});
  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => getIt<HomeCubit>()),
      BlocProvider(create: (_) => getIt<CommunityBrowseCubit>()),
    ],
    child: BlocListener<HomeCubit, RequestState<HomeOverview>>(
      listenWhen: (_, state) =>
          state.status == RequestStatus.failure && state.data != null,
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
  final _heroKey = GlobalKey();
  final _quickAccessKey = GlobalKey();
  bool _communityVisible = true;
  bool _notificationsOpen = false;
  bool _safetyBoxOpen = false;
  bool _suggestionOpen = false;
  bool _communityOpen = false;
  bool _heroBehindStatusBar = true;
  StreamSubscription<AuthStatus>? _authChanges;
  bool _initialized = false;
  @override
  void initState() {
    super.initState();
    _authChanges = getIt<AuthCubit>().stream.listen((status) {
      if (!_initialized || !mounted) return;
      context.read<HomeCubit>().reset();
      unawaited(context.read<HomeCubit>().load(fresh: true));
      final community = context.read<CommunityBrowseCubit>()..reset();
      if (status == AuthStatus.authenticated) unawaited(community.load());
      setState(() => _communityVisible = true);
    });
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    final auth = getIt<AuthCubit>();
    try {
      if (auth.state == AuthStatus.unknown) await auth.restore();
    } on Exception {
      // Public Home remains available when local session restoration fails.
    }
    if (!mounted) return;
    _initialized = true;
    unawaited(context.read<HomeCubit>().load());
    if (auth.state == AuthStatus.authenticated) {
      unawaited(context.read<CommunityBrowseCubit>().load());
    }
  }

  bool? _hasJoined(RequestState<CommunityOverview> community) {
    if (getIt<AuthCubit>().state != AuthStatus.authenticated) return false;
    if (community.status != RequestStatus.success) return null;
    return community.data?.hasJoined;
  }

  Future<void> _membership() async {
    final cubit = context.read<CommunityBrowseCubit>();
    if (cubit.state.status == RequestStatus.loading) {
      await cubit.stream.firstWhere(
        (state) => state.status != RequestStatus.loading,
      );
    } else {
      await cubit.load();
    }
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
    final box = _heroKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final visible =
        box.localToGlobal(Offset(0, box.size.height)).dy >
        MediaQuery.viewPaddingOf(context).top;
    if (visible != _heroBehindStatusBar) {
      setState(() => _heroBehindStatusBar = visible);
    }
  }

  @override
  void dispose() {
    _attachedScroll?.removeListener(_updateSystemBars);
    unawaited(_authChanges?.cancel());
    super.dispose();
  }

  Future<void> _changePreference(Future<void> Function() change) async {
    try {
      await change();
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          const CacheFailure().localizedMessage(context),
        );
      }
    }
  }

  Widget _notificationBell(PushController push) => ListenableBuilder(
    listenable: push,
    builder: (context, _) => HomeHeaderAction(
      buttonKey: const ValueKey('home-notifications'),
      tooltip: context.l10n.account_notifications,
      icon: Assets.icons.svg.account.notificationsHeader,
      unread: (push.unreadCount ?? 0) > 0,
      onTap: () => unawaited(_openNotifications(push)),
    ),
  );

  Future<void> _openNotifications(PushController push) async {
    if (_notificationsOpen) return;
    _notificationsOpen = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final auth = push.auth;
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
      final auth = getIt<AuthCubit>();
      if (auth.state == AuthStatus.unknown) await auth.restore();
      if (!mounted) return;
      final action = await SafetyBoxSheet.show(
        context,
        authenticated: auth.state == AuthStatus.authenticated,
      );
      if (!mounted || action == null) return;
      if (action == SafetyBoxAction.open) {
        await context.router.root.push(const SaveBoxRoute());
        return;
      }
      if (action == SafetyBoxAction.account) {
        if (getIt<AuthCubit>().state == AuthStatus.authenticated) {
          AutoTabsRouter.of(context).navigate(const AccountRoute());
        }
        return;
      }
      unawaited(
        context.router.root.push(
          action == SafetyBoxAction.signIn
              ? SignInRoute()
              : CreateAccountRoute(),
        ),
      );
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
      final auth = getIt<AuthCubit>();
      if (auth.state == AuthStatus.authenticated &&
          context.read<CommunityBrowseCubit>().state.status ==
              RequestStatus.failure) {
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
      final state = context.read<CommunityBrowseCubit>().state;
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
    } else if (destination == HomeDestination.news) {
      context.router.root.push(const NewsRoute());
    } else if (destination == HomeDestination.support) {
      context.router.root.push(SupportRoute());
    } else if (destination == HomeDestination.visa) {
      context.router.root.push(VisaRoute());
    } else if (destination == HomeDestination.calculator) {
      context.router.root.push(CalculatorRoute());
    } else if (destination == HomeDestination.signIn) {
      if (getIt<AuthCubit>().state == AuthStatus.authenticated) {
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
    final settings = getIt<AppSettings>();
    final push = getIt.isRegistered<PushController>()
        ? getIt<PushController>()
        : null;
    final overview =
        context.watch<HomeCubit>().state.data ?? HomeOverview.marketing;
    final overlay =
        _heroBehindStatusBar || context.theme.brightness == Brightness.dark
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
                  await Future.wait([
                    context.read<HomeCubit>().load(fresh: true),
                    if (getIt<AuthCubit>().state == AuthStatus.authenticated)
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
                      SliverToBoxAdapter(
                        child: BlocBuilder<AuthCubit, AuthStatus>(
                          bloc: getIt<AuthCubit>(),
                          builder: (context, authStatus) => HomeHeroSection(
                            authenticated:
                                authStatus == AuthStatus.authenticated,
                            key: _heroKey,
                            scrollController: _scroll,
                            overview: overview,
                            onServices: () =>
                                _navigate(HomeDestination.services),
                            onSignIn: () => _navigate(HomeDestination.signIn),
                            notificationAction: push == null
                                ? null
                                : _notificationBell(push),
                            onSafetyBox: () =>
                                _navigate(HomeDestination.safetyBox),
                            onTheme: () => _changePreference(
                              () => settings.setThemeMode(
                                context.theme.brightness == Brightness.light
                                    ? ThemeMode.dark
                                    : ThemeMode.light,
                              ),
                            ),
                            onLanguage: () => _changePreference(
                              () => settings.setLanguage(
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
                              CommunityBrowseCubit,
                              RequestState<CommunityOverview>
                            >(
                              builder: (context, community) => HomeContent(
                                key: ValueKey(getIt<AuthCubit>().revision),
                                overview: overview,
                                form: form,
                                quickAccessKey: _quickAccessKey,
                                communityVisible: _communityVisible,
                                communityJoined: _hasJoined(community),
                                communityLoading:
                                    community.status == RequestStatus.loading,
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
