import 'package:flutter/material.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../data/services/appointments_clock.dart';
import '../../domain/entities/appointment.dart';

class AppointmentPickers {
  const AppointmentPickers(this.clock);
  final AppointmentsClock clock;
  DateTime get _now => clock.now().toUtc().add(AppointmentDates.officeOffset);

  bool selectable(DateTime day) =>
      day.weekday <= DateTime.friday &&
      DateTime.utc(day.year, day.month, day.day, 18).isAfter(_now);

  Future<DateTime?> date(BuildContext context, DateTime? day) async {
    final today = AppointmentDates.day(_now);
    var first = today;
    while (!selectable(first)) {
      first = first.add(const Duration(days: 1));
    }
    final value = await showDatePicker(
      context: context,
      currentDate: today,
      firstDate: first,
      initialDate: day != null && selectable(day) ? day : first,
      lastDate: DateTime(9999, 12, 31),
      selectableDayPredicate: selectable,
    );
    return value == null ? null : AppointmentDates.day(value);
  }

  Future<TimeOfDay?> time(
    BuildContext context,
    DateTime? day,
    TimeOfDay? time,
  ) {
    final now = _now;
    final hour = day != null && AppointmentDates.sameDay(day, now)
        ? (now.hour + 1).clamp(10, 18)
        : 10;
    return showTimePicker(
      context: context,
      initialTime: time ?? TimeOfDay(hour: hour, minute: 0),
      helpText: context.l10n.appointments_time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }
}
