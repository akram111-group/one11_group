import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:local_auth/local_auth.dart';

import '../../../../core/data/models/enum/languages_enum.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../../auth/data/services/biometric_login_service.dart';
import '../../../auth/presentation/blocs/biometric_access/biometric_access_bloc.dart';
import '../../../auth/presentation/blocs/logout/logout_bloc.dart';
import '../../../auth/presentation/widgets/biometric_login_feedback.dart';
import '../../../community/presentation/widgets/community_sheet.dart';
import '../../../notifications/presentation/blocs/push/push_bloc.dart';
import '../../../notifications/presentation/notification_inbox.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';
import '../../../settings/presentation/blocs/settings/settings_bloc.dart';
import '../../../suggestion/presentation/widgets/suggestion_sheet.dart';
import '../../domain/entities/account_overview.dart';
import '../../domain/entities/personal_details.dart';
import '../account_destination.dart';
import '../blocs/account/account_bloc.dart';
import '../widgets/account_content.dart';
import '../widgets/delete_account_dialog.dart';
import 'account_security_screen.dart';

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
    final auth = getIt<AuthBloc>();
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
  Widget build(BuildContext context) => BlocBuilder<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    builder: (context, status) => status == AuthStatus.authenticated
        ? BlocProvider(
            key: ValueKey(getIt<AuthBloc>().revision),
            create: (_) => getIt<AccountBloc>()..add(AccountRequested()),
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
  final _logout = getIt<LogoutBloc>();
  final _push = getIt.isRegistered<PushBloc>() ? getIt<PushBloc>() : null;

  StreamSubscription<PushState>? _pushUpdates;
  void _pushChanged(PushState state) {
    if (mounted) setState(() {});
  }

  final _biometrics = getIt<BiometricAccessBloc>();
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
    _pushUpdates = _push?.stream.listen(_pushChanged);
    unawaited(_loadBiometrics());
  }

  Future<void> _loadBiometrics() async {
    final completed = _biometrics.stream
        .where((state) => state is BiometricAccessReady)
        .take(1)
        .drain<void>();
    _biometrics.add(const BiometricAccessRequested(forSignIn: false));
    await completed;
    if (!mounted) return;
    if (_biometrics.state case BiometricAccessReady(
      :final enabled,
      :final types,
    )) {
      setState(() {
        _biometricEnabled = enabled;
        _biometricTypes = types;
        _biometricBusy = false;
      });
    }
  }

  Future<void> _changeBiometrics() async {
    if (_biometricBusy) return;
    setState(() => _biometricBusy = true);
    try {
      final enabling = !_biometricEnabled;
      final completed = _biometrics.stream
          .where((state) => state is BiometricAccessCompleted)
          .take(1)
          .drain<void>();
      _biometrics.add(
        BiometricPreferenceRequested(
          enable: enabling,
          reason: context.l10n.biometric_enable_reason,
        ),
      );
      await completed;
      if (!mounted) return;
      final outcome = _biometrics.state;
      if (outcome is! BiometricAccessCompleted) return;
      final result = outcome.result;
      final error = biometricLoginError(context, result);
      if (error != null) {
        getIt<NavigationService>().showMessage(
          enabling && result == BiometricLoginResult.invalidSession
              ? context.l10n.biometric_enable_sign_in_first
              : error,
        );
      }
      if (result == BiometricLoginResult.success) {
        await _loadBiometrics();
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
    unawaited(_biometrics.close());
    unawaited(_pushUpdates?.cancel());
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
    final settings = getIt<SettingsBloc>();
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
      settings.add(SettingsLanguageChanged(selected));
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
        final auth = getIt<AuthBloc>();
        final revision = auth.revision;
        await _push?.beforeLogout();
        if (revision != auth.revision || !mounted) return;
        final completed = _logout.stream
            .where(
              (state) => state is LogoutSuccessful || state is LogoutFailure,
            )
            .take(1)
            .drain<void>();
        _logout.add(LogoutRequested());
        await completed;
        if (!mounted) return;
        final failure = _logout.state.failure;
        if (failure != null) {
          getIt<NavigationService>().showMessage(
            failure.localizedMessage(context),
          );
        }
        if (getIt<AuthBloc>().state == AuthStatus.unauthenticated) {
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
      getIt<SettingsBloc>().add(SettingsThemeChanged(mode));
      return;
    }
    if (destination == AccountDestination.suggestion) {
      if (_suggestionOpen) return;
      _suggestionOpen = true;
      try {
        await SuggestionSheet.show(
          context,
          profile: widget.guest ? null : data,
        );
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
          context.read<AccountBloc>().add(AccountRequested());
        }
      } finally {
        _communityOpen = false;
      }
      return;
    }
    if (destination == AccountDestination.contact) {
      await context.router.root.push(const ContactUsRoute());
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
        await DeleteAccountDialog.show(context);
      } finally {
        _deletionOpen = false;
      }
      return;
    }
    if (destination == AccountDestination.personalDetails) {
      final saved = await context.router.root.push<PersonalDetails>(
        const PersonalDetailsRoute(),
      );
      if (mounted && saved != null) {
        context.read<AccountBloc>().add(AccountRequested());
      }
      return;
    }
    if (destination == AccountDestination.safetyBoxPin) {
      final saved = await context.router.root.push<bool>(
        data.pinStatus == SafetyBoxPinStatus.configured
            ? AccountSecurityRoute(action: AccountSecurityAction.changePin)
            : const SafetyBoxPinRoute(),
      );
      if (mounted && saved == true) {
        context.read<AccountBloc>().add(AccountRequested());
      }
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
      context.read<AccountBloc>().add(
        AccountPreferencesChanged(notifications: !data.notificationsEnabled),
      );
      return;
    }
    getIt<NavigationService>().showMessage(
      context.l10n.page_unavailable_message,
    );
  }

  Widget _content(AccountOverview overview, {bool busy = false}) =>
      BlocBuilder<LogoutBloc, LogoutState>(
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
          signOutBusy: state is LogoutLoading,
          biometricEnabled: _biometricEnabled,
          biometricBusy: _biometricBusy,
          biometricLabel: _biometricTypes.isEmpty
              ? null
              : biometricLoginLabel(context, _biometricTypes),
          onNavigate: (destination) => _navigate(destination, overview),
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
                  : BlocListener<AccountBloc, AccountState>(
                      listener: (context, state) {
                        if (state is AccountFailure && state.data != null) {
                          getIt<NavigationService>().showMessage(
                            state.failure.localizedMessage(context),
                          );
                        } else if (state is AccountSuccessful) {
                          final id = state.data?.userId;
                          if (id != null && _push != null) {
                            unawaited(_push.applyProfileDefault(id));
                          }
                        }
                      },
                      child: BlocBuilder<AccountBloc, AccountState>(
                        bloc: context.read<AccountBloc>(),
                        builder: (context, state) {
                          if (state is AccountInitial) {
                            return const SizedBox.shrink();
                          }
                          if (state is AccountLoading && state.data == null) {
                            return const Center(
                              child: CircularProgressIndicator.adaptive(),
                            );
                          }
                          if (state is AccountFailure && state.data == null) {
                            return BaseErrorWidget(
                              failure: state.failure,
                              onRetry: () => context.read<AccountBloc>().add(
                                AccountRequested(),
                              ),
                            );
                          }
                          final overview = state.data!;
                          return _content(
                            overview,
                            busy: state is AccountLoading,
                          );
                        },
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
