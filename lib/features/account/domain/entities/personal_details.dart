import '../../../auth/domain/entities/dialing_country.dart';

class PersonalDetails {
  const PersonalDetails({
    required this.firstName,
    required this.lastName,
    required this.dateOfBirth,
    required this.email,
    required this.country,
    required this.nationalNumber,
    this.avatar,
  });
  final String firstName, lastName, email, nationalNumber;
  final DateTime? dateOfBirth;
  final DialingCountry country;
  final Uri? avatar;
}
