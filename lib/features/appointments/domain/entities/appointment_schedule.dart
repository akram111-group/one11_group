import 'appointment.dart';
import 'appointment_request.dart';

typedef ScheduleService = ({int id, String label, String slug});
typedef ScheduleCountry = ({String name, String iso, String dial});

class ScheduleOptions {
  const ScheduleOptions({
    required this.services,
    required this.countries,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.mobile,
    required this.areaCode,
    required this.maxBytes,
    required this.canLink,
  });
  final List<ScheduleService> services;
  final List<ScheduleCountry> countries;
  final String firstName, lastName, email, mobile, areaCode;
  final int maxBytes;
  final bool canLink;
}

class ScheduleRequest {
  const ScheduleRequest({
    required this.service,
    required this.country,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.mobile,
    required this.method,
    required this.officeTime,
    this.location = '',
    this.notes = '',
  });
  final ScheduleService service;
  final ScheduleCountry country;
  final String firstName, lastName, email, mobile, location, notes;
  final MeetingType method;
  final DateTime officeTime;

  static bool validTime(DateTime time, DateTime now) =>
      time.weekday <= DateTime.friday &&
      time.hour >= 9 &&
      time.hour * 60 + time.minute <= 18 * 60 &&
      time.isAfter(now.toUtc().add(AppointmentDates.officeOffset));
  static bool validMobile(String value) =>
      RegExp(r'^\d{5,15}$').hasMatch(value);
  static bool validEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value);

  bool validFor(ScheduleOptions options, DateTime now) =>
      options.services.contains(service) &&
      options.countries.contains(country) &&
      firstName.trim().isNotEmpty &&
      lastName.trim().isNotEmpty &&
      validEmail(email) &&
      validMobile(mobile) &&
      email.toLowerCase() == options.email.toLowerCase() &&
      (options.mobile.isEmpty || mobile == options.mobile) &&
      (options.areaCode.isEmpty || options.areaCode == country.dial) &&
      notes.length <= 255 &&
      validTime(officeTime, now);
}
