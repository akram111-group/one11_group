/// Client input only; backend payload names and normalization remain in data.
/// No generated string representation exposes the password.
class RegistrationDetails {
  const RegistrationDetails({
    required this.fullName,
    required this.callingCode,
    required this.nationalNumber,
    required this.email,
    required this.password,
    required this.acceptedTerms,
  });

  final String fullName;
  final String callingCode;
  final String nationalNumber;
  final String email;
  final String password;
  final bool acceptedTerms;
}
