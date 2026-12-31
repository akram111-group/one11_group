import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/appointment.dart';
import 'appointments_styles.dart';

class AppointmentItem extends StatelessWidget {
  const AppointmentItem({
    required this.appointment,
    required this.onSelected,
    this.listView = false,
    this.grouped = false,
    super.key,
  });
  final Appointment appointment;
  final VoidCallback onSelected;
  final bool listView, grouped;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final time = AppointmentsStyles.appointmentTime(
        context,
        appointment.displayStart,
      );
      final title = AppointmentsStyles.title(context, appointment);
      final status = AppointmentsStyles.status(context, appointment);
      final advisor = appointment.advisorLabel(rtl);
      final metadata = [
        if (appointment.format case final format?)
          AppointmentsStyles.meetingType(context, format, compact: listView),
        if (status.isNotEmpty) status,
        if (advisor.isNotEmpty) advisor,
        if (appointment.subId ?? appointment.mainId case final id?) '#$id',
      ].join(' · ');
      final icons = AppointmentsStyles.itemIcons(
        appointment,
        listView: listView,
      );
      final titleStyle = AppointmentsStyles.text(
        context,
        AppTypography.appointmentsItemTitle,
      );
      final text = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: titleStyle),
          Text.rich(
            TextSpan(
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: AppointmentsStyles.icon(context, icons.$1, size: 13),
                ),
                TextSpan(text: ' $time'),
                if (metadata.isNotEmpty) ...[
                  const TextSpan(text: ' · '),
                  if (appointment.format != null)
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: appointment.format == AppointmentFormat.phoneCall
                          ? Icon(
                              Icons.phone_outlined,
                              size: 13,
                              color: context.colors.portalSupportingText,
                            )
                          : AppointmentsStyles.icon(
                              context,
                              icons.$2,
                              size: 13,
                            ),
                    ),
                  TextSpan(text: ' $metadata'),
                ],
              ],
            ),
            style: AppointmentsStyles.text(
              context,
              AppTypography.appointmentsMetadata,
              color: context.colors.portalSupportingText,
            ),
          ),
        ],
      );
      final stacked =
          listView &&
          MediaQuery.textScalerOf(context).scale(titleStyle.fontSize!) > 20;
      final chevron = AppointmentsStyles.icon(
        context,
        icons.$3,
        directional: true,
      );
      final content = InkWell(
        key: ValueKey('appointment-item-${appointment.id}'),
        onTap: onSelected,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: grouped ? 0 : 16.0.wMin,
            vertical: 14.0.hMax,
          ),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [_badge(context), const Spacer(), chevron]),
                    SizedBox(height: 8.0.hMax),
                    text,
                  ],
                )
              : Row(
                  children: [
                    if (listView) ...[
                      _badge(context),
                      SizedBox(width: 14.0.wMin),
                    ],
                    Expanded(child: text),
                    SizedBox(width: 14.0.wMin),
                    chevron,
                  ],
                ),
        ),
      );
      return Semantics(
        button: true,
        label:
            '${DateFormat.yMMMMd(AppointmentsStyles.locale(context)).format(appointment.displayStart)}, $title, $time, $metadata',
        onTap: onSelected,
        excludeSemantics: true,
        child: grouped
            ? content
            : Material(
                color: context.colors.accountCardSurface,
                borderRadius: BorderRadius.circular(22.0.r),
                clipBehavior: Clip.antiAlias,
                child: content,
              ),
      );
    },
  );
  Widget _badge(BuildContext context) {
    final month = AppointmentsStyles.badgeMonth(
      context,
      appointment.displayStart,
    );
    final day = AppointmentsStyles.number(
      context,
      appointment.displayStart.day,
    );
    final monthStyle = AppointmentsStyles.text(
      context,
      AppTypography.appointmentsBadgeMonth,
      color: context.colors.portalSupportingText,
    );
    final dayStyle = AppointmentsStyles.text(
      context,
      AppTypography.appointmentsBadgeDay,
    );
    Size measure(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final size = painter.size;
      painter.dispose();
      return size;
    }

    final m = measure(month, monthStyle), d = measure(day, dayStyle);
    final width = math.max(48.0.wMin, math.max(m.width, d.width) + 12.0.wMin);
    final monthHeight = math.max(19.0.hMax, m.height + 6.0.hMax);
    final dayHeight = math.max(29.0.hMax, d.height + 6.0.hMax);
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(12.0.r),
      ),
      child: Column(
        children: [
          SizedBox(
            height: monthHeight,
            child: Center(child: Text(month, style: monthStyle)),
          ),
          SizedBox(
            height: dayHeight,
            child: Center(child: Text(day, style: dayStyle)),
          ),
        ],
      ),
    );
  }
}
