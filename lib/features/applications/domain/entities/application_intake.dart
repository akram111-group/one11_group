import '../../../services/domain/entities/service_detail.dart';

class Applicant {
  const Applicant(
    this.userId,
    this.first,
    this.last,
    this.email,
    this.dial,
    this.mobile,
    this.birth,
  );
  final int userId;
  final String first, last, email, dial, mobile;
  final DateTime? birth;
  bool get hasContact =>
      email.isNotEmpty && mobile.isNotEmpty && dial.isNotEmpty;
}

class FormQuestion {
  const FormQuestion(this.index, this.en, this.ar);
  final int index;
  final String en, ar;
}

class IntakeOptions {
  const IntakeOptions(
    this.service,
    this.serviceId,
    this.applicant,
    this.nationalities,
    this.destinations,
  );
  final PublicService service;
  final int serviceId;
  final Applicant applicant;
  final Map<String, String> nationalities;
  final Map<int, String> destinations;
}

bool adultOn(DateTime dob, DateTime today) =>
    dob.year >= 1900 &&
    !DateTime(
      today.year - 18,
      today.month,
      today.day,
    ).isBefore(DateTime(dob.year, dob.month, dob.day));

class ApplicationDraft {
  const ApplicationDraft({
    required this.options,
    required this.first,
    required this.last,
    required this.nationality,
    required this.residence,
    this.birth,
    this.destination,
    this.answers = const {},
    this.transferLink = '',
    this.attestationType,
    this.package,
  });
  final IntakeOptions options;
  final String first, last, nationality, residence;
  final DateTime? birth;
  final int? destination;
  final Map<int, String> answers;
  final String transferLink;
  final String? attestationType, package;
  static const types = ['Government', 'CBI', 'RBI', 'other'];
  static const packages = ['SinglePackage', 'PerDocument'];
}
