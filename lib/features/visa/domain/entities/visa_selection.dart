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
    this.requiresItinerary = false,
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
  final bool requiresItinerary;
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
    this.trip,
  });
  final VisaCountry passport, destination;
  final VisaCountry? residencyPermit;
  final VisaTrip? trip;
}

class VisaTrip {
  const VisaTrip({
    required this.from,
    required this.to,
    required this.visit,
    required this.days,
    required this.birth,
    required this.birthCountry,
    required this.expiry,
    required this.gender,
  });
  final String from, to, gender, birthCountry;
  final DateTime visit, birth, expiry;
  final int days;
  bool get valid {
    final airport = RegExp(r'^[A-Z]{3}$');
    final now = DateTime.now();
    return RegExp(r'^[A-Z]{2}$').hasMatch(birthCountry) &&
        airport.hasMatch(from) &&
        airport.hasMatch(to) &&
        from != to &&
        ['M', 'F'].contains(gender) &&
        days > 0 &&
        !birth.isAfter(now) &&
        !visit.isBefore(DateTime(now.year, now.month, now.day)) &&
        expiry.isAfter(visit);
  }
}
