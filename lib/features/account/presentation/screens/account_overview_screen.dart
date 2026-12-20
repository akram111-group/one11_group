import 'dart:async';
import 'package:dartz/dartz.dart' show Unit;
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
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/request_builder.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/account_overview.dart';
import '../../domain/entities/personal_details.dart';
import '../../../auth/presentation/blocs/logout_cubit.dart';
import '../../../suggestion/presentation/widgets/suggestion_sheet.dart';
import '../../../community/presentation/widgets/community_sheet.dart';
import '../account_destination.dart';
import '../blocs/account_cubit.dart';
import '../widgets/account_content.dart';

@RoutePage()
class AccountOverviewScreen extends StatefulWidget {
  const AccountOverviewScreen({super.key});
  @override
  State<AccountOverviewScreen> createState() => _AccountOverviewScreenState();
}

class _AccountOverviewScreenState extends State<AccountOverviewScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(_restoreSession());
  }

  Future<void> _restoreSession() async {
    final auth = getIt<AuthCubit>();
    if (auth.state != AuthStatus.unknown) return;
    try {
      await auth.restore();
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          const CacheFailure().localizedMessage(context),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthStatus>(
    bloc: getIt<AuthCubit>(),
    builder: (context, status) => status == AuthStatus.authenticated
        ? BlocProvider(
            key: ValueKey(getIt<AuthCubit>().revision),
            create: (_) => getIt<AccountCubit>()..load(),
            child: const _AccountBody(guest: false),
          )
        : const _AccountBody(guest: true),
  );
}

class _AccountBody extends StatefulWidget {
  const _AccountBody({required this.guest});
  final bool guest;
  @override
  State<_AccountBody> createState() => _AccountBodyState();
}

class _AccountBodyState extends State<_AccountBody> {
  final _logout = getIt<LogoutCubit>();
  bool _signingOut = false;
  bool _changingPreference = false;
  bool _suggestionOpen = false;
  bool _communityOpen = false;
  bool _paymentsOpen = false;

  @override
  void dispose() {
    unawaited(_logout.close());
    super.dispose();
  }

  Future<void> _savePreference(Future<void> Function() save) async {
    if (_changingPreference) return;
    _changingPreference = true;
    try {
      await save();
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(
          const CacheFailure().localizedMessage(context),
        );
      }
    } finally {
      _changingPreference = false;
    }
  }

  Future<void> _language() async {
    final settings = getIt<AppSettings>();
    final selected = await BaseSheet.show<LanguageEnum>(
      context,
      useRootNavigator: true,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(context.l10n.language_title, style: context.titleLarge),
          ),
          for (final language in LanguageEnum.values)
            ListTile(
              key: ValueKey('account-language-${language.code}'),
              title: Text(language.translate),
              selected: language == settings.language,
              trailing: language == settings.language
                  ? const Icon(Icons.check)
                  : null,
              onTap: () => Navigator.of(context).pop(language),
            ),
        ],
      ),
    );
    if (mounted && selected != null) {
      await _savePreference(() => settings.setLanguage(selected));
    }
  }

  Future<void> _signOut() async {
    if (_signingOut) return;
    _signingOut = true;
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(context.l10n.account_sign_out_question),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(context.l10n.account_cancel),
            ),
            TextButton(
              key: const ValueKey('account-confirm-sign-out'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(context.l10n.account_sign_out),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await _savePreference(() async {
        final router = context.router.root;
        await _logout.logout();
        if (!mounted) return;
        final failure = _logout.state.failure;
        if (failure != null) {
          getIt<NavigationService>().showMessage(
            failure.localizedMessage(context),
          );
        }
        if (getIt<AuthCubit>().state == AuthStatus.unauthenticated) {
          await router.replaceAll([SignInRoute()]);
        }
      });
    } finally {
      _signingOut = false;
    }
  }

  Future<void> _navigate(
    AccountDestination destination,
    AccountOverview data,
  ) async {
    if (destination == AccountDestination.language) {
      await _language();
      return;
    }
    if (destination == AccountDestination.darkAppearance) {
      final mode = context.theme.brightness == Brightness.dark
          ? ThemeMode.light
          : ThemeMode.dark;
      await _savePreference(() => getIt<AppSettings>().setThemeMode(mode));
      return;
    }
    if (destination == AccountDestination.suggestion) {
      if (_suggestionOpen) return;
      _suggestionOpen = true;
      try {
        await SuggestionSheet.show(context);
      } finally {
        _suggestionOpen = false;
      }
      return;
    }
    if (destination == AccountDestination.community) {
      if (_communityOpen) return;
      _communityOpen = true;
      try {
        final joined = await CommunitySheet.show(context);
        if (mounted && joined && !widget.guest) {
          await context.read<AccountCubit>().load();
        }
      } finally {
        _communityOpen = false;
      }
      return;
    }
    if (destination == AccountDestination.support) {
      await context.router.root.push(SupportRoute());
      return;
    }
    if (widget.guest) {
      unawaited(context.router.root.push(SignInRoute()));
      return;
    }
    if (destination == AccountDestination.personalDetails ||
        destination == AccountDestination.emailMobile) {
      final saved = await context.router.root.push<PersonalDetails>(
        const PersonalDetailsRoute(),
      );
      if (mounted && saved != null) await context.read<AccountCubit>().load();
      return;
    }
    if (destination == AccountDestination.safetyBoxPin) {
      final saved = await context.router.root.push<bool>(
        const SafetyBoxPinRoute(),
      );
      if (mounted && saved == true) await context.read<AccountCubit>().load();
      return;
    }
    if (destination == AccountDestination.payments) {
      if (_paymentsOpen) return;
      _paymentsOpen = true;
      try {
        await context.router.push(PaymentsRoute());
      } finally {
        _paymentsOpen = false;
      }
      return;
    }
    if (destination == AccountDestination.signOut) {
      await _signOut();
      return;
    }
    if (destination == AccountDestination.biometric) {
      await context.read<AccountCubit>().updatePreferences(
        biometricSignIn: !data.biometricSignInEnabled,
      );
      return;
    }
    if (destination == AccountDestination.notificationPreference) {
      await context.read<AccountCubit>().updatePreferences(
        notifications: !data.notificationsEnabled,
      );
      return;
    }
    getIt<NavigationService>().showMessage(
      context.l10n.page_unavailable_message,
    );
  }

  Widget _content(AccountOverview overview, {bool busy = false}) =>
      BlocBuilder<LogoutCubit, RequestState<Unit>>(
        bloc: _logout,
        builder: (context, state) => AccountContent(
          overview: overview,
          guest: widget.guest,
          busy: busy,
          signOutBusy: state.status == RequestStatus.loading,
          onNavigate: (destination) =>
              unawaited(_navigate(destination, overview)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final overlay = context.theme.brightness == Brightness.light
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        statusBarColor: context.colors.blackAlpha0,
        systemNavigationBarColor: context.colors.surface,
        systemNavigationBarIconBrightness:
            context.theme.brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: ColoredBox(
        key: const ValueKey('account-screen'),
        color: context.colors.surface,
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: widget.guest
                  ? _content(const AccountOverview.guest())
                  : BlocListener<AccountCubit, RequestState<AccountOverview>>(
                      listenWhen: (_, state) =>
                          state.status == RequestStatus.failure &&
                          state.data != null,
                      listener: (context, state) =>
                          getIt<NavigationService>().showMessage(
                            state.failure!.localizedMessage(context),
                          ),
                      child: RequestBuilder<AccountOverview>(
                        retainData: true,
                        cubit: context.read<AccountCubit>(),
                        onRetry: context.read<AccountCubit>().load,
                        builder: (context, overview) => _content(
                          overview!,
                          busy:
                              context.read<AccountCubit>().state.status ==
                              RequestStatus.loading,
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
