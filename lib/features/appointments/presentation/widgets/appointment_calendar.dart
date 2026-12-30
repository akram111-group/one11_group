import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/appointment.dart';
import '../blocs/appointments/appointments_bloc.dart';
import 'appointments_styles.dart';

class AppointmentCalendar extends StatefulWidget {
  const AppointmentCalendar({
    required this.state,
    required this.onMonth,
    required this.onDay,
    super.key,
  });
  final AppointmentsState state;
  final ValueChanged<int> onMonth;
  final ValueChanged<DateTime> onDay;
  @override
  State<AppointmentCalendar> createState() => _AppointmentCalendarState();
}

class _AppointmentCalendarState extends State<AppointmentCalendar> {
  final _horizontal = ScrollController();
  String? _focus;
  @override
  void dispose() {
    _horizontal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final dayStyle = AppointmentsStyles.text(
      context,
      AppTypography.appointmentsDay,
    );
    final boldStyle = dayStyle.copyWith(fontWeight: FontWeight.w700);
    final painter = TextPainter(
      text: TextSpan(
        text: AppointmentsStyles.number(context, 30),
        style: boldStyle,
      ),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final diameter = math.max(
      36.0.wMin,
      math.max(painter.width, painter.height) + 8.0.wMin,
    );
    painter.dispose();
    final rowHeight = math.max(48.0.hMax, diameter + 12.0.hMax);
    final first = AppointmentDates.month(state.month);
    final count = AppointmentDates.daysInMonth(first);
    final leading = first.weekday - 1;
    final rows = (leading + count + 6) ~/ 7;
    return Container(
      key: const ValueKey('appointment-calendar'),
      padding: EdgeInsets.fromLTRB(16.0.wMin, 10.0.hMax, 16.0.wMin, 16.0.hMax),
      decoration: BoxDecoration(
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(22.0.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              _monthButton(
                context,
                previous: true,
                enabled: state.month.year > 1 || state.month.month > 1,
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  liveRegion: true,
                  child: Text(
                    AppointmentsStyles.month(context, state.month),
                    key: const ValueKey('appointments-month-label'),
                    textAlign: TextAlign.center,
                    style: AppointmentsStyles.text(
                      context,
                      AppTypography.appointmentsMonth,
                    ),
                  ),
                ),
              ),
              _monthButton(
                context,
                previous: false,
                enabled: state.month.year < 9999 || state.month.month < 12,
              ),
            ],
          ),
          SizedBox(height: 10.0.hMax),
          LayoutBuilder(
            builder: (context, bounds) {
              final width = math.max(
                bounds.maxWidth,
                (diameter + 4.0.wMin) * 7,
              );
              final cellWidth = width / 7;
              final focus =
                  '${state.selectedDay}:$width:${bounds.maxWidth}:${Directionality.of(context)}';
              if (_focus != focus) {
                _focus = focus;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted || !_horizontal.hasClients) return;
                  final start = (state.selectedDay.weekday - 1) * cellWidth;
                  if (start < _horizontal.offset ||
                      start + cellWidth >
                          _horizontal.offset + bounds.maxWidth) {
                    _horizontal.jumpTo(
                      (start - (bounds.maxWidth - cellWidth) / 2).clamp(
                        0,
                        _horizontal.position.maxScrollExtent,
                      ),
                    );
                  }
                });
              }
              return SingleChildScrollView(
                key: const ValueKey('appointments-calendar-horizontal'),
                controller: _horizontal,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: width,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          for (var weekday = 1; weekday <= 7; weekday++)
                            SizedBox(
                              width: cellWidth,
                              child: Semantics(
                                label: DateFormat.EEEE(
                                  AppointmentsStyles.locale(context),
                                ).format(DateTime.utc(2024, 1, weekday)),
                                excludeSemantics: true,
                                child: Text(
                                  AppointmentsStyles.weekday(context, weekday),
                                  textAlign: TextAlign.center,
                                  style: AppointmentsStyles.text(
                                    context,
                                    AppTypography.appointmentsWeekday,
                                    color: context.colors.portalSupportingText,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 4.0.hMax),
                      for (var row = 0; row < rows; row++) ...[
                        if (row > 0) SizedBox(height: 4.0.hMax),
                        Row(
                          children: [
                            for (var column = 0; column < 7; column++)
                              SizedBox(
                                width: cellWidth,
                                height: rowHeight,
                                child: _day(
                                  context,
                                  row * 7 + column - leading + 1,
                                  count,
                                  diameter,
                                  dayStyle,
                                  boldStyle,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _monthButton(
    BuildContext context, {
    required bool previous,
    required bool enabled,
  }) => IconButton(
    key: ValueKey(
      previous ? 'appointments-previous-month' : 'appointments-next-month',
    ),
    tooltip: previous
        ? context.l10n.appointments_previous_month
        : context.l10n.appointments_next_month,
    onPressed: enabled ? () => widget.onMonth(previous ? -1 : 1) : null,
    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    padding: EdgeInsets.zero,
    alignment: previous
        ? AlignmentDirectional.centerStart
        : AlignmentDirectional.centerEnd,
    icon: Container(
      width: 36.0.wMin,
      height: 36.0.wMin,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.colors.surface,
      ),
      child: AppointmentsStyles.icon(
        context,
        previous
            ? Assets.icons.svg.appointments.previousMonth
            : Assets.icons.svg.appointments.nextMonth,
        color: context.colors.onSurface,
        directional: true,
      ),
    ),
  );
  Widget _day(
    BuildContext context,
    int number,
    int count,
    double diameter,
    TextStyle normal,
    TextStyle bold,
  ) {
    if (number < 1 || number > count) return const SizedBox.shrink();
    final state = widget.state;
    final date = DateTime.utc(state.month.year, state.month.month, number);
    final selected = AppointmentDates.sameDay(date, state.selectedDay);
    final today = AppointmentDates.sameDay(date, state.today);
    final events = state.calendar.data?.days.contains(number) ?? false;
    final label = [
      DateFormat.yMMMMEEEEd(AppointmentsStyles.locale(context)).format(date),
      if (today) context.l10n.appointments_today,
      if (events) context.l10n.appointments_has_events,
    ].join(', ');
    return Semantics(
      label: label,
      button: true,
      selected: selected,
      excludeSemantics: true,
      onTap: () => widget.onDay(date),
      child: InkWell(
        key: ValueKey('appointments-day-$number'),
        onTap: () => widget.onDay(date),
        borderRadius: BorderRadius.circular(999.0.r),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: diameter,
              height: diameter,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? context.colors.gold500 : null,
                border: today && !selected
                    ? Border.all(color: context.colors.gold500, width: 2.0.wMin)
                    : null,
              ),
              child: Text(
                AppointmentsStyles.number(context, number),
                style: (selected || today ? bold : normal).copyWith(
                  color: selected
                      ? context.colors.brown950
                      : context.colors.onSurface,
                ),
              ),
            ),
            SizedBox(height: 2.0.hMax),
            Container(
              key: events ? ValueKey('appointments-dot-$number') : null,
              width: 6.0.wMin,
              height: 6.0.wMin,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: events
                    ? context.colors.gold500
                    : context.colors.blackAlpha0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
