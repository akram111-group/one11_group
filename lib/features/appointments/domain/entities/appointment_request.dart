import 'appointment.dart';

typedef AppointmentAgent = ({int id, String name});

enum MeetingType { virtual, physical, phone }

/// A request for a UAE wall time, distinct from a confirmed appointment.
class AppointmentRequest {
  const AppointmentRequest({
    required this.applicationId,
    required this.day,
    required this.hour,
    required this.minute,
    required this.type,
    this.location = '',
    this.original,
    this.agent,
  });

  // A direct client request has no linked application.
  final int? applicationId;
  final int hour, minute;
  final DateTime day;
  final MeetingType type;
  final String location;
  final Appointment? original;
  final AppointmentAgent? agent;
  bool get requestSameAgent =>
      original?.canRequestSameAgent == true && agent?.id == original!.advisorId;

  DateTime get officeTime =>
      DateTime.utc(day.year, day.month, day.day, hour, minute);
  DateTime get startsAtUtc =>
      officeTime.subtract(AppointmentDates.officeOffset);

  bool validAt(DateTime now) =>
      (applicationId == null ? original == null : applicationId! > 0) &&
      (agent == null || (agent!.id > 0 && agent!.name.trim().isNotEmpty)) &&
      day.weekday <= DateTime.friday &&
      hour >= 9 &&
      hour <= 18 &&
      minute >= 0 &&
      minute < 60 &&
      (hour < 18 || minute == 0) &&
      startsAtUtc.isAfter(now) &&
      (type != MeetingType.physical || location.trim().isNotEmpty) &&
      (original == null ||
          (original!.applicationId == applicationId &&
              original!.canRequestChange(now) &&
              original!.startsAtUtc.millisecondsSinceEpoch ~/ 60000 !=
                  startsAtUtc.millisecondsSinceEpoch ~/ 60000));
}

enum AppointmentRequestResult { submitted, rejected, uncertain }
