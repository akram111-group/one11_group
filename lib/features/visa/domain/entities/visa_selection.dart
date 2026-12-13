enum VisaField { passport, residency, destination }

class VisaCountry {
  const VisaCountry({
    required this.id,
    required this.name,
    required this.arabicName,
    required this.flag,
  });
  final String id, name, arabicName;

  /// Original design uses country emoji; API content can supply the same text.
  final String flag;
  String label(bool arabic) => arabic ? arabicName : name;
}

class VisaOptions {
  VisaOptions({
    required List<VisaCountry> passports,
    required List<VisaCountry> destinations,
    required List<VisaCountry> residencyPermits,
    this.initialPassportId,
    this.initialDestinationId,
  }) : passports = List.unmodifiable(passports),
       destinations = List.unmodifiable(destinations),
       residencyPermits = List.unmodifiable(residencyPermits);
  final List<VisaCountry> passports, destinations, residencyPermits;
  final String? initialPassportId, initialDestinationId;
  List<VisaCountry> choices(VisaField field) => switch (field) {
    VisaField.passport => passports,
    VisaField.destination => destinations,
    VisaField.residency => residencyPermits,
  };
}

class VisaSelection {
  const VisaSelection({this.passportId, this.residencyId, this.destinationId});
  final String? passportId, residencyId, destinationId;
  String? id(VisaField field) => switch (field) {
    VisaField.passport => passportId,
    VisaField.residency => residencyId,
    VisaField.destination => destinationId,
  };
}

class VisaCheckRequest {
  const VisaCheckRequest({
    required this.passport,
    required this.destination,
    this.residencyPermit,
  });
  final VisaCountry passport, destination;
  final VisaCountry? residencyPermit;
}
