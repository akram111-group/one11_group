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
import '../../../auth/data/services/biometric_login_service.dart';
import '../../../auth/presentation/widgets/biometric_login_feedback.dart';
import 'package:local_auth/local_auth.dart';
import '../../../suggestion/presentation/widgets/suggestion_sheet.dart';
import '../../../community/presentation/widgets/community_sheet.dart';
import '../../../notifications/presentation/notification_inbox.dart';
import '../../../notifications/presentation/push_controller.dart';
import '../account_destination.dart';
import '../blocs/account_cubit.dart';
import '../widgets/account_content.dart';
import '../widgets/delete_account_dialog.dart';
import 'account_security_screen.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';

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
  final _push = getIt.isRegistered<PushController>()
      ? getIt<PushController>()
      : null;

  void _pushChanged() {
    if (mounted) setState(() {});
  }

  final _biometrics = getIt<BiometricLoginService>();
  bool _biometricEnabled = false, _biometricBusy = true;
  List<BiometricType> _biometricTypes = [];
  bool _signingOut = false;
  bool _changingPreference = false;
  bool _suggestionOpen = false;
  bool _communityOpen = false;
  bool _paymentsOpen = false;
  bool _deletionOpen = false;

  @override
  void initState() {
    super.initState();
    _push?.addListener(_pushChanged);
    unawaited(_loadBiometrics());
  }

  Future<void> _loadBiometrics() async {
    try {
      final enabled = await _biometrics.isEnabled();
      final types = enabled
          ? await _biometrics.availableBiometrics()
          : <BiometricType>[];
      if (mounted) {
        setState(() {
          _biometricEnabled = enabled;
          _biometricTypes = types;
        });
      }
    } on Exception {
      // Keep off if local settings cannot be read.
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  Future<void> _changeBiometrics() async {
    if (_biometricBusy) return;
    setState(() => _biometricBusy = true);
    try {
      final enabling = !_biometricEnabled;
      final result = enabling
          ? await _biometrics.enable(context.l10n.biometric_enable_reason)
          : await _biometrics.disable();
      if (!mounted) return;
      final error = biometricLoginError(context, result);
      if (error != null) {
        getIt<NavigationService>().showMessage(
          enabling && result == BiometricLoginResult.invalidSession
              ? context.l10n.biometric_enable_sign_in_first
              : error,
        );
      }
      if (result == BiometricLoginResult.success) {
        final enabled = await _biometrics.isEnabled();
        final types = enabled
            ? await _biometrics.availableBiometrics()
            : <BiometricType>[];
        if (mounted) {
          setState(() {
            _biometricEnabled = enabled;
            _biometricTypes = types;
          });
        }
      } else if (enabling &&
          result == BiometricLoginResult.invalidSession &&
          mounted) {
        final router = context.router.root;
        await router.push(
          SignInRoute(
            onAuthenticated: () {
              router.maybePop();
            },
          ),
        );
      }
    } on Exception {
      if (mounted) {
        getIt<NavigationService>().showMessage(context.l10n.biometric_failed);
      }
    } finally {
      if (mounted) setState(() => _biometricBusy = false);
    }
  }

  @override
  void dispose() {
    _push?.removeListener(_pushChanged);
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
        final auth = getIt<AuthCubit>();
        final revision = auth.revision;
        await _push?.beforeLogout();
        if (revision != auth.revision || !mounted) return;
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
    final push = _push;
    if (push != null && destination == AccountDestination.notifications) {
      await NotificationInbox.show(
        context,
        push,
        roles: data.roles,
        userId: data.userId,
      );
      return;
    }
    if (push != null &&
        destination == AccountDestination.notificationPreference) {
      final id = data.userId;
      if (id == null || _signingOut || _deletionOpen) return;
      final result = await push.setEnabled(id, !push.enabledFor(id));
      if (!mounted) return;
      final message = switch (result) {
        PushResult.denied => context.l10n.push_permission_denied,
        PushResult.unavailable => context.l10n.push_unavailable,
        PushResult.failed => context.l10n.push_update_failed,
        _ => null,
      };
      if (message != null) getIt<NavigationService>().showMessage(message);
      return;
    }
    if (destination == AccountDestination.deleteAccount) {
      if (_deletionOpen || _signingOut) return;
      _deletionOpen = true;
      try {
        await showDialog<void>(
          context: context,
          useRootNavigator: true,
          barrierDismissible: false,
          builder: (_) => const DeleteAccountDialog(),
        );
      } finally {
        _deletionOpen = false;
      }
      return;
    }
    if (destination == AccountDestination.personalDetails) {
      final saved = await context.router.root.push<PersonalDetails>(
        const PersonalDetailsRoute(),
      );
      if (mounted && saved != null) await context.read<AccountCubit>().load();
      return;
    }
    if (destination == AccountDestination.safetyBoxPin) {
      final saved = await context.router.root.push<bool>(
        data.pinStatus == SafetyBoxPinStatus.configured
            ? AccountSecurityRoute(action: AccountSecurityAction.changePin)
            : const SafetyBoxPinRoute(),
      );
      if (mounted && saved == true) await context.read<AccountCubit>().load();
      return;
    }
    if (destination == AccountDestination.password) {
      await context.router.root.push<bool>(
        AccountSecurityRoute(action: AccountSecurityAction.password),
      );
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
      await _changeBiometrics();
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
          overview: _push == null
              ? overview
              : overview.withPreferences(
                  notifications: _push.enabledFor(overview.userId),
                ),
          unreadCount: widget.guest ? null : _push?.unreadCount,
          guest: widget.guest,
          busy: busy || (_push?.busy ?? false),
          signOutBusy: state.status == RequestStatus.loading,
          biometricEnabled: _biometricEnabled,
          biometricBusy: _biometricBusy,
          biometricLabel: _biometricTypes.isEmpty
              ? null
              : biometricLoginLabel(context, _biometricTypes),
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
