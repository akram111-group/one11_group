import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../core/data/utils/configuration.dart';
import '../core/presentation/blocs/auth/auth_bloc.dart';
import '../core/presentation/routes/app_router.dart';
import '../core/presentation/routes/navigation_service.dart';
import '../core/theme/app_system_ui.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/dimensions.dart';
import '../core/utils/app_links/app_links_utils.dart';
import '../core/utils/ext/build_context_ext.dart';
import '../core/utils/forms/validators/max_platform_file_size_validator.dart';
import '../core/utils/forms/validators/password_pattern_validator.dart';
import '../core/utils/forms/validators/url_validator.dart';
import '../features/account/domain/entities/pin_reset_token.dart';
import '../features/account/presentation/screens/account_security_screen.dart';
import '../features/settings/presentation/blocs/settings/settings_bloc.dart';
import '../gen/localizations_generated/l10n.dart';
import '../injection.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  final _router = getIt<AppRouter>();
  late final _routerConfig = _router.config(
    navigatorObservers: () => [AutoRouteObserver()],
  );
  final _settings = getIt<SettingsBloc>();
  StreamSubscription<Uri>? _linkSubscription;
  bool _resetLinkOpen = false;

  @override
  void initState() {
    super.initState();
    unawaited(_restoreSession());
    unawaited(_listenForLinks());
  }

  Future<void> _listenForLinks() async {
    try {
      final links = getIt<AppLinksUtils>();
      final initial = await links.initialLink();
      if (!mounted) return;
      _linkSubscription = links.links.listen(
        _openPinResetLink,
        onError: (Object _) {},
      );
      if (mounted && initial != null) _openPinResetLink(initial);
    } on Exception {
      // Link delivery may be unavailable in a preview or platform test.
    }
  }

  void _openPinResetLink(Uri link) {
    if (!mounted || _resetLinkOpen) return;
    final token = PinResetToken.fromLink(
      link,
      Uri.parse(getIt<Configuration>().baseUrl),
    );
    if (token == null) return;
    _resetLinkOpen = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await _router.push(
          AccountSecurityRoute(
            action: AccountSecurityAction.confirmPinReset,
            initialToken: token,
          ),
        );
      } finally {
        _resetLinkOpen = false;
      }
    });
    // A warm link may arrive while the app is idle with no frame scheduled.
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void dispose() {
    unawaited(_linkSubscription?.cancel());
    super.dispose();
  }

  Future<void> _restoreSession() async {
    final auth = getIt<AuthBloc>();
    if (auth.state != AuthStatus.unknown) return;
    try {
      await auth.restore();
    } on Exception {
      // Keep the session retryable if secure storage is temporarily unavailable.
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final navigation = getIt<NavigationService>();
        final context = navigation.messengerKey.currentContext;
        if (context != null) {
          navigation.showMessage(context.l10n.something_went_wrong_message);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) => ScreenUtilInit(
    designSize: const Size(AppDimens.designWidth, AppDimens.designHeight),
    minTextAdapt: true,
    splitScreenMode: true,
    builder: (context, child) => BlocConsumer<SettingsBloc, SettingsState>(
      bloc: _settings,
      listenWhen: (_, state) => state is SettingsSaveFailure,
      listener: (_, state) {
        final messenger =
            getIt<NavigationService>().messengerKey.currentContext;
        if (messenger != null) {
          getIt<NavigationService>().showMessage(
            messenger.l10n.something_went_wrong_message,
          );
        }
      },
      builder: (context, settings) => MaterialApp.router(
        scaffoldMessengerKey: getIt<NavigationService>().messengerKey,
        onGenerateTitle: (context) => context.l10n.app_name,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.provideThemeData(
          language: settings.language,
          brightness: Brightness.light,
        ),
        darkTheme: AppTheme.provideThemeData(
          language: settings.language,
          brightness: Brightness.dark,
        ),
        themeMode: settings.themeMode,
        locale: settings.language.asLocale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.delegate.supportedLocales,
        routerConfig: _routerConfig,
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppSystemUi.forSurface(context.colors.surface),
          child: ReactiveFormConfig(
            validationMessages: {
              'server': (message) => message as String,
              MaxPlatformFileSizeValidator.validationKey: (_) =>
                  context.l10n.file_too_large_message,
              PasswordPatternValidator.validationKey: (error) => context.l10n
                  .password_pattern_message((error as Map)['minLength'] as int),
              UrlValidator.validationKey: (_) =>
                  context.l10n.invalid_url_message,
              ValidationMessage.required: (_) =>
                  context.l10n.field_required_message,
              ValidationMessage.email: (_) =>
                  context.l10n.invalid_email_message,
              ValidationMessage.minLength: (_) =>
                  context.l10n.invalid_value_message,
              ValidationMessage.maxLength: (_) =>
                  context.l10n.invalid_value_message,
              ValidationMessage.min: (_) => context.l10n.invalid_value_message,
              ValidationMessage.max: (_) => context.l10n.invalid_value_message,
              ValidationMessage.pattern: (_) =>
                  context.l10n.invalid_value_message,
              ValidationMessage.requiredTrue: (_) =>
                  context.l10n.field_required_message,
              ValidationMessage.mustMatch: (_) =>
                  context.l10n.values_must_match_message,
              ValidationMessage.number: (_) =>
                  context.l10n.invalid_value_message,
            },
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
              child: ScrollConfiguration(
                behavior: const ScrollBehavior().copyWith(
                  physics: const BouncingScrollPhysics(),
                ),
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
