enum AppointmentFormat { videoCall, officeVisit, phoneCall }

class Appointment {
  const Appointment({
    required this.id,
    required this.title,
    required this.arabicTitle,
    required this.startsAtUtc,
    required this.utcOffsetMinutes,
    this.format,
    this.advisor = '',
    this.arabicAdvisor = '',
    this.advisorId,
    this.applicationId,
    this.mainId,
    this.subId,
    this.status = '',
  });
  final String id, title, arabicTitle, advisor, arabicAdvisor;
  final DateTime startsAtUtc;
  final int utcOffsetMinutes;
  final AppointmentFormat? format;
  final int? advisorId;
  bool get canRequestSameAgent =>
      (advisorId ?? 0) > 0 && advisor.trim().isNotEmpty;
  // Only the details response supplies the application database key.
  final int? applicationId;
  // Public references may be prefixed codes, unlike the numeric database key.
  final String? mainId, subId;
  final String status;
  bool get linked => mainId != null || subId != null;

  bool canRequestChange(DateTime now) =>
      linked &&
      applicationId != null &&
      startsAtUtc.isAfter(now) &&
      const {
        'pending',
        'scheduled',
        'approved',
        'confirmed',
        'underreview',
        'proposed',
        'rescheduled',
      }.contains(status.toLowerCase());

  /// Calendar wall time supplied by the appointment's office offset.
  DateTime get displayStart =>
      startsAtUtc.toUtc().add(Duration(minutes: utcOffsetMinutes));
  String label(bool rtl) => rtl && arabicTitle.isNotEmpty ? arabicTitle : title;
  String advisorLabel(bool rtl) =>
      rtl && arabicAdvisor.isNotEmpty ? arabicAdvisor : advisor;
}

class AppointmentMonth {
  AppointmentMonth({
    required DateTime month,
    required Set<int> days,
    this.partial = false,
  }) : month = AppointmentDates.month(month),
       days = Set.unmodifiable(days);
  final DateTime month;
  final Set<int> days;
  final bool partial;
}

abstract final class AppointmentDates {
  // The API sends office wall times with no offset. Match the UAE calendar.
  static const officeOffset = Duration(hours: 4);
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
