/// Transient own-account input. Never persist or print password values.
class PasswordChange {
  PasswordChange({
    required this.current,
    required this.password,
    required this.confirmation,
  }) {
    if (current.length < 8 ||
        current.length > 100 ||
        !validNewPassword(password) ||
        password != confirmation) {
      throw ArgumentError(
        'Current password and valid matching passwords required',
      );
    }
  }
  final String current, password, confirmation;
  static bool validNewPassword(String value) =>
      value.length >= 8 &&
      value.length <= 100 &&
      RegExp('[a-z]').hasMatch(value) &&
      RegExp('[A-Z]').hasMatch(value) &&
      RegExp('[0-9]').hasMatch(value);
  @override
  String toString() => 'PasswordChange(redacted)';
}
