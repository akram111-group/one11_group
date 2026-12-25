import '../../../safety_box/domain/entities/safety_box_pin_status.dart';

/// Account data supplied by the profile API. No example identity is used by the
/// production repository. Avatar resources may be remote or bundled test data.
class AccountOverview {
  const AccountOverview({
    required this.name,
    required this.email,
    this.userId,
    this.roles = const {},
    this.avatar,
    this.verifiedWithUaePass = false,
    this.overduePayments,
    this.passwordChangedMonthsAgo,
    this.pinStatus,
    this.biometricSignInEnabled = false,
    this.notificationsEnabled = false,
    this.hasUnreadNotifications = false,
  });
  const AccountOverview.guest() : this(name: '', email: '');

  final String name, email;
  final int? userId;
  final Set<String> roles;
  final Uri? avatar;
  final bool verifiedWithUaePass;
  final int? overduePayments, passwordChangedMonthsAgo;
  final SafetyBoxPinStatus? pinStatus;
  final bool biometricSignInEnabled,
      notificationsEnabled,
      hasUnreadNotifications;

  AccountOverview withPreferences({
    bool? biometricSignIn,
    bool? notifications,
  }) => AccountOverview(
    name: name,
    email: email,
    userId: userId,
    roles: roles,
    avatar: avatar,
    verifiedWithUaePass: verifiedWithUaePass,
    overduePayments: overduePayments,
    passwordChangedMonthsAgo: passwordChangedMonthsAgo,
    pinStatus: pinStatus,
    biometricSignInEnabled: biometricSignIn ?? biometricSignInEnabled,
    notificationsEnabled: notifications ?? notificationsEnabled,
    hasUnreadNotifications: hasUnreadNotifications,
  );
}
