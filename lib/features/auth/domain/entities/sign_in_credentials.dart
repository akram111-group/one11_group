/// Application-level values, independent of the future backend JSON contract.
sealed class SignInCredentials {
  const SignInCredentials();
}

final class PhoneSignInCredentials extends SignInCredentials {
  const PhoneSignInCredentials({
    required this.callingCode,
    required this.nationalNumber,
    required this.password,
  });
  final String callingCode;
  final String nationalNumber;
  final String password;
}

final class EmailSignInCredentials extends SignInCredentials {
  const EmailSignInCredentials({required this.email, required this.password});
  final String email;
  final String password;
}
