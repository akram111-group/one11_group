import '../../../../core/data/models/session_tokens.dart';

sealed class SignInResult {
  const SignInResult();
}

final class SignInAuthenticated extends SignInResult {
  const SignInAuthenticated(this.tokens);
  final SessionTokens tokens;
}

/// Contains only the verification destination, never the password or OTP.
final class SignInVerificationRequired extends SignInResult {
  const SignInVerificationRequired({required this.username, this.areaCode});
  final String username;
  final String? areaCode;
  bool get isEmail => areaCode == null;
  String get destination => isEmail ? username : '+$areaCode $username';

  bool get isValid => isEmail
      ? RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(username)
      : RegExp(r'^[0-9]+$').hasMatch(username) &&
            RegExp(r'^[0-9]+$').hasMatch(areaCode!);
}
