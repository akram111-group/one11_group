import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../../core/data/utils/app_info.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';
import '../../../settings/presentation/blocs/settings/settings_bloc.dart';
import '../../domain/entities/account_overview.dart';
import '../account_destination.dart';
import 'account_profile_card.dart';
import 'account_settings_row.dart';
import 'account_styles.dart';

class AccountContent extends StatefulWidget {
  const AccountContent({
    required this.overview,
    required this.guest,
    required this.onNavigate,
    this.unreadCount,
    this.busy = false,
    this.signOutBusy = false,
    this.biometricEnabled,
    this.biometricBusy = false,
    this.biometricLabel,
    super.key,
  });
  final AccountOverview overview;
  final int? unreadCount;
  final bool guest, busy, signOutBusy;
  final bool? biometricEnabled;
  final bool biometricBusy;
  final String? biometricLabel;
  final Future<void> Function(AccountDestination) onNavigate;
  @override
  State<AccountContent> createState() => _AccountContentState();
}

class _AccountContentState extends State<AccountContent> {
  final _scroll = ScrollController();
  late final Future<PackageInfo> _appInfo = getIt<AppInfo>().info;

  Future<void> _openRow(AccountDestination destination) async {
    if (destination != AccountDestination.community ||
        widget.guest ||
        !_scroll.hasClients) {
      return widget.onNavigate(destination);
    }
    // Keep the profile behind the join sheet, then return to the tapped row.
    final position = _scroll.position;
    final offset = position.pixels;
    position.jumpTo(position.minScrollExtent);
    try {
      await widget.onNavigate(destination);
    } finally {
      if (mounted && _scroll.hasClients && _scroll.position == position) {
        position.jumpTo(
          offset.clamp(position.minScrollExtent, position.maxScrollExtent),
        );
      }
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.account;
    final data = widget.overview;
    final settings = getIt<SettingsBloc>();
    AccountSettingsRow row(
      AccountDestination destination,
      String label,
      SvgGenImage icon, {
      SvgGenImage? arrow,
      String? detail,
      bool? toggle,
    }) => AccountSettingsRow(
      destination: destination,
      label: label,
      icon: icon,
      arrow: arrow,
      detail: detail,
      toggleValue: toggle,
      busy:
          (destination == AccountDestination.signOut && widget.signOutBusy) ||
          (destination == AccountDestination.biometric &&
              widget.biometricBusy) ||
          (toggle != null &&
              destination != AccountDestination.darkAppearance &&
              widget.busy),
      onTap: () => _openRow(destination),
    );
    return Scrollbar(
      controller: _scroll,
      child: SingleChildScrollView(
        controller: _scroll,
        primary: false,
        key: const PageStorageKey('account-scroll'),
        padding: EdgeInsets.only(
          bottom: 40.0.hMax + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.0.wMin),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.l10n.home_nav_account,
                        style: AccountStyles.text(
                          context,
                          AppTypography.accountTitle,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('account-notifications'),
                    tooltip: context.l10n.account_notifications,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                    onPressed: () =>
                        widget.onNavigate(AccountDestination.notifications),
                    padding: EdgeInsets.all(4.0.wMin),
                    icon: Container(
                      width: 40.0.wMin,
                      height: 40.0.wMin,
                      decoration: BoxDecoration(
                        color: context.colors.accountCardSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          AccountStyles.icon(
                            context,
                            a.notificationsHeader,
                            size: 21,
                          ),
                          if ((widget.unreadCount ?? 0) > 0)
                            PositionedDirectional(
                              key: const ValueKey('account-unread-count'),
                              top: 0,
                              end: 0,
                              child: Badge.count(
                                count: widget.unreadCount!,
                                maxCount: 99,
                                backgroundColor:
                                    context.theme.colorScheme.error,
                                textColor: context.theme.colorScheme.onError,
                              ),
                            )
                          else if (widget.unreadCount == null &&
                              data.hasUnreadNotifications)
                            PositionedDirectional(
                              key: const ValueKey('account-unread-dot'),
                              top: 6.0.wMin,
                              end: 6.0.wMin,
                              child: Container(
                                width: 10.0.wMin,
                                height: 10.0.wMin,
                                decoration: BoxDecoration(
                                  color: context.colors.gold500,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: context.colors.surface,
                                    width: 2.0.wMin,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 16.0.hMax),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 24.0.wMin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AccountProfileCard(
                    overview: data,
                    guest: widget.guest,
                    onTap: () =>
                        widget.onNavigate(AccountDestination.personalDetails),
                  ),
                  SizedBox(height: 24.0.hMax),
                  AccountSection(
                    title: context.l10n.account_profile,
                    children: [
                      row(
                        AccountDestination.personalDetails,
                        context.l10n.account_personal_details,
                        a.personal,
                        arrow: a.personalArrow,
                      ),
                    ],
                  ),
                  SizedBox(height: 24.0.hMax),
                  AccountSection(
                    title: context.l10n.account_billing,
                    children: [
                      row(
                        AccountDestination.payments,
                        context.l10n.account_payments,
                        a.payments,
                        arrow: a.paymentsArrow,
                        detail:
                            data.overduePayments != null &&
                                data.overduePayments! > 0
                            ? context.l10n.account_overdue_count(
                                data.overduePayments!,
                              )
                            : null,
                      ),
                    ],
                  ),
                  SizedBox(height: 24.0.hMax),
                  AccountSection(
                    title: context.l10n.account_security,
                    children: [
                      row(
                        AccountDestination.password,
                        context.l10n.account_password,
                        a.password,
                        arrow: a.passwordArrow,
                        detail: data.passwordChangedMonthsAgo == null
                            ? null
                            : context.l10n.account_password_months(
                                data.passwordChangedMonthsAgo!,
                              ),
                      ),
                      row(
                        AccountDestination.safetyBoxPin,
                        context.l10n.account_pin,
                        a.pin,
                        arrow: a.pinArrow,
                        detail: switch (data.pinStatus) {
                          SafetyBoxPinStatus.configured =>
                            context.l10n.account_pin_set,
                          SafetyBoxPinStatus.notSet =>
                            context.l10n.account_pin_not_set,
                          null => null,
                        },
                      ),
                      row(
                        AccountDestination.biometric,
                        widget.biometricLabel ??
                            (context.theme.platform == TargetPlatform.iOS
                                ? context.l10n.account_face_id
                                : context.l10n.account_biometrics),
                        a.biometric,
                        toggle:
                            widget.biometricEnabled ??
                            data.biometricSignInEnabled,
                      ),
                    ],
                  ),
                  SizedBox(height: 24.0.hMax),
                  AccountSection(
                    title: context.l10n.account_preferences,
                    children: [
                      row(
                        AccountDestination.language,
                        context.l10n.language_title,
                        a.language,
                        arrow: a.languageArrow,
                        detail: settings.language.translate,
                      ),
                      row(
                        AccountDestination.darkAppearance,
                        context.l10n.account_dark,
                        a.dark,
                        toggle: context.theme.brightness == Brightness.dark,
                      ),
                      row(
                        AccountDestination.notificationPreference,
                        context.l10n.account_notifications,
                        a.notifications,
                        toggle: data.notificationsEnabled,
                      ),
                    ],
                  ),
                  SizedBox(height: 24.0.hMax),
                  AccountSection(
                    title: context.l10n.account_help,
                    children: [
                      row(
                        AccountDestination.support,
                        context.l10n.account_support,
                        a.support,
                        arrow: a.supportArrow,
                      ),
                      row(
                        AccountDestination.community,
                        context.l10n.account_community,
                        a.community,
                        arrow: a.communityArrow,
                      ),
                      row(
                        AccountDestination.suggestion,
                        context.l10n.account_suggestion,
                        a.suggestion,
                        arrow: a.suggestionArrow,
                      ),
                      row(
                        AccountDestination.contact,
                        context.l10n.account_contact,
                        a.contact,
                        arrow: a.contactArrow,
                      ),
                    ],
                  ),
                  if (!widget.guest) ...[
                    SizedBox(height: 24.0.hMax),
                    AccountSection(
                      children: [
                        row(
                          AccountDestination.signOut,
                          context.l10n.account_sign_out,
                          a.signOut,
                          arrow: a.signOutArrow,
                        ),
                      ],
                    ),
                    SizedBox(height: 24.0.hMax),
                    TextButton(
                      key: const ValueKey('account-delete'),
                      onPressed: () =>
                          widget.onNavigate(AccountDestination.deleteAccount),
                      child: Text(
                        context.l10n.account_delete,
                        style: AccountStyles.text(
                          context,
                          AppTypography.safetyBoxSecondaryAction,
                          color: context.colors.accountSupportingText,
                        ).copyWith(decoration: TextDecoration.underline),
                      ),
                    ),
                  ],
                  SizedBox(height: 12.0.hMax),
                  FutureBuilder<PackageInfo>(
                    future: _appInfo,
                    builder: (context, snapshot) => Text(
                      key: const ValueKey('account-version'),
                      snapshot.hasData
                          ? context.l10n.account_app_version(
                              snapshot.data!.version,
                            )
                          : context.l10n.account_app_label,
                      textAlign: TextAlign.center,
                      style: AccountStyles.text(
                        context,
                        AppTypography.accountFooter,
                        color: context.colors.accountSupportingText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
