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
import '../../../../core/presentation/widgets/request_builder.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/home_overview.dart';
import '../../../safety_box/presentation/widgets/safety_box_sheet.dart';
import '../blocs/home_cubit.dart';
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
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<HomeCubit>()..load(),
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
  bool _safetyBoxOpen = false;
  bool _suggestionOpen = false;
  bool _communityOpen = false;
  bool _heroBehindStatusBar = true;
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
      await CommunitySheet.show(context);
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
      AutoTabsRouter.of(context).navigate(tab);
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
    } else if (destination == HomeDestination.citizenship) {
      context.router.root.push(const CitizenshipRoute());
    } else if (destination == HomeDestination.realEstate) {
      context.router.root.push(const RealEstateRoute());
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
    final hasHero = context.watch<HomeCubit>().state.data != null;
    final overlay =
        (hasHero && _heroBehindStatusBar) ||
            context.theme.brightness == Brightness.dark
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
        builder: (context, form, child) => RequestBuilder<HomeOverview>(
          retainData: true,
          cubit: context.read<HomeCubit>(),
          onRetry: () => context.read<HomeCubit>().load(),
          builder: (context, overview) => SafeArea(
            top: false,
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: RefreshIndicator(
                  onRefresh: context.read<HomeCubit>().load,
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
                              overview: overview!,
                              onServices: () =>
                                  _navigate(HomeDestination.services),
                              onSignIn: () => _navigate(HomeDestination.signIn),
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
                          child: HomeContent(
                            overview: overview!,
                            form: form,
                            quickAccessKey: _quickAccessKey,
                            communityVisible: _communityVisible,
                            onDismissCommunity: () =>
                                setState(() => _communityVisible = false),
                            onNavigate: _navigate,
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
      ),
    );
  }
}
