enum AppointmentFormat { videoCall, officeVisit }

class Appointment {
  const Appointment({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.startsAtUtc,
    required this.utcOffsetMinutes,
    required this.format,
    required this.advisor,
    required this.arabicAdvisor,
  });
  final String id, title, arabicTitle, advisor, arabicAdvisor;
  final DateTime startsAtUtc;
  final int utcOffsetMinutes;
  final AppointmentFormat format;

  /// Calendar wall time supplied by the appointment's office offset.
  DateTime get displayStart =>
      startsAtUtc.toUtc().add(Duration(minutes: utcOffsetMinutes));
  String label(bool rtl) => rtl ? arabicTitle : title;
  String advisorLabel(bool rtl) => rtl ? arabicAdvisor : advisor;
}

class AppointmentMonth {
  AppointmentMonth({required DateTime month, required Set<int> days})
    : month = AppointmentDates.month(month),
      days = Set.unmodifiable(days);
  final DateTime month;
  final Set<int> days;
}

abstract final class AppointmentDates {
  static DateTime day(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
  static DateTime month(DateTime value) =>
      DateTime.utc(value.year, value.month);
  static bool sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
  static bool sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;
  static int daysInMonth(DateTime value) =>
      DateTime.utc(value.year, value.month + 1, 0).day;
}
