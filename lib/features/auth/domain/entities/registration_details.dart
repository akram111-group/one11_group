import 'package:file_picker/file_picker.dart';

/// Client input only; backend payload names and normalization remain in data.
/// No generated string representation exposes the password.
class RegistrationDetails {
  const RegistrationDetails({
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.callingCode,
    required this.nationalNumber,
    required this.email,
    required this.password,
    required this.passwordConfirmation,
    required this.acceptedTerms,
    this.nationality,
    this.profileImage,
  });

  final String firstName;
  final String lastName;
  final DateTime dateOfBirth;
  final String callingCode;
  final String nationalNumber;
  final String email;
  final String password;
  final String passwordConfirmation;
  final bool acceptedTerms;
  final String? nationality;
  final PlatformFile? profileImage;
}
