/// Form data, not proof of UAE PASS verification. The real backend/provider
/// contract must supply verification and map dates/identifiers to its payload.
class UaePassSignUpDetails {
  const UaePassSignUpDetails({
    this.emiratesId,
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.email,
    required this.callingCode,
    required this.nationalNumber,
    required this.password,
    required this.acceptedTerms,
  });
  final String? emiratesId;
  final String firstName;
  final String lastName;
  final DateTime dateOfBirth;
  final String email;
  final String callingCode;
  final String nationalNumber;
  final String password;
  final bool acceptedTerms;
  // Confirmation is a UI-only check and is never sent or stored here.
}
