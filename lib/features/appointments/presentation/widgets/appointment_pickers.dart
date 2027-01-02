import 'package:flutter/material.dart';
import '../../../../core/theme/app_radius.dart';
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
    FocusScope.of(context).unfocus();
    final now = _now;
    final hour = day != null && AppointmentDates.sameDay(day, now)
        ? (now.hour + 1).clamp(10, 18)
        : 10;
    return showTimePicker(
      context: context,
      initialTime: time ?? TimeOfDay(hour: hour, minute: 0),
      helpText: context.l10n.appointments_time,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: _clockTheme(context),
            textSelectionTheme: TextSelectionThemeData(
              cursorColor: context.colors.onPrimary,
              selectionHandleColor: context.colors.onPrimary,
              selectionColor: context.colors.onPrimary.withValues(alpha: .18),
            ),
          ),
          child: child!,
        ),
      ),
    );
  }

  TimePickerThemeData _clockTheme(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final ink = WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? colors.onPrimary
          : colors.onSurface,
    );
    final fill = WidgetStateColor.resolveWith(
      (states) => states.contains(WidgetState.selected)
          ? colors.primary
          : colors.accountCardSurface,
    );
    final field = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.field),
    );
    return TimePickerThemeData(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.dialog),
      ),
      helpTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      hourMinuteColor: fill,
      hourMinuteTextColor: ink,
      hourMinuteShape: field,
      hourMinuteTextStyle: text.displaySmall?.copyWith(
        fontWeight: FontWeight.w600,
        height: 1.15,
      ),
      dayPeriodShape: field,
      dayPeriodBorderSide: BorderSide(color: colors.outline),
      dayPeriodColor: fill,
      dayPeriodTextColor: ink,
      dayPeriodTextStyle: text.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      dialHandColor: colors.primary,
      dialBackgroundColor: colors.accountCardSurface,
      dialTextColor: ink,
      dialTextStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w500),
      entryModeIconColor: colors.onSurface,
      cancelButtonStyle: TextButton.styleFrom(
        foregroundColor: colors.onSurface,
      ),
      confirmButtonStyle: TextButton.styleFrom(
        foregroundColor: colors.onPrimary,
        backgroundColor: colors.primary,
        minimumSize: const Size(88, 44),
        shape: const StadiumBorder(),
      ),
    );
  }
}
