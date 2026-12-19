import 'package:injectable/injectable.dart';
import '../../../domain/entities/appointment.dart';

/// Public Figma reference data. No real customer bookings are bundled.
@lazySingleton
class AppointmentsDesignContent {
  AppointmentMonth month(DateTime month) => AppointmentMonth(
    month: month,
    days: {
      for (final item in all)
        if (AppointmentDates.sameMonth(month, item.displayStart))
          item.displayStart.day,
    },
  );
  List<Appointment> get all => [
    wealthReview,
    Appointment(
      id: 'design-biometrics',
      title: 'Biometrics appointment',
      arabicTitle: 'موعد البصمات',
      startsAtUtc: DateTime.utc(2026, 11, 12, 6),
      utcOffsetMinutes: 240,
      format: AppointmentFormat.officeVisit,
      advisor: 'Dubai office',
      arabicAdvisor: 'مكتب دبي',
    ),
    Appointment(
      id: 'design-diligence',
      title: 'Due diligence interview',
      arabicTitle: 'مقابلة العناية الواجبة',
      startsAtUtc: DateTime.utc(2026, 11, 24, 11, 30),
      utcOffsetMinutes: 240,
      format: AppointmentFormat.videoCall,
      advisor: 'M. Rahman',
      arabicAdvisor: 'م. رحمن',
    ),
    Appointment(
      id: 'design-cbi',
      title: 'CBI consultation',
      arabicTitle: 'استشارة الجنسية بالاستثمار',
      startsAtUtc: DateTime.utc(2026, 10, 12, 10),
      utcOffsetMinutes: 240,
      format: AppointmentFormat.officeVisit,
      advisor: 'M. Rahman',
      arabicAdvisor: 'م. رحمن',
    ),
    Appointment(
      id: 'design-attestation',
      title: 'Attestation drop-off',
      arabicTitle: 'تسليم مستندات التصديق',
      startsAtUtc: DateTime.utc(2026, 9, 2, 5, 30),
      utcOffsetMinutes: 240,
      format: AppointmentFormat.officeVisit,
      advisor: 'Front desk',
      arabicAdvisor: 'مكتب الاستقبال',
    ),
  ];
  Appointment get wealthReview => Appointment(
    id: 'design-wealth-review',
    title: 'Private wealth review',
    arabicTitle: 'مراجعة الثروات الخاصة',
    startsAtUtc: DateTime.utc(2026, 10, 30, 7),
    utcOffsetMinutes: 240,
    format: AppointmentFormat.videoCall,
    advisor: 'S. Haddad',
    arabicAdvisor: 'س. حداد',
  );
}
