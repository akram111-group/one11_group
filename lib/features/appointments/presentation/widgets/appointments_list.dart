import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/appointment.dart';
import 'appointment_item.dart';
import 'appointments_styles.dart';

class AppointmentsList extends StatelessWidget {
  const AppointmentsList({
    required this.items,
    required this.nowUtc,
    required this.onSelected,
    super.key,
  });
  final List<Appointment> items;
  final DateTime nowUtc;
  final ValueChanged<Appointment> onSelected;
  @override
  Widget build(BuildContext context) {
    final upcoming =
        items.where((item) => !item.startsAtUtc.isBefore(nowUtc)).toList()
          ..sort((a, b) => a.startsAtUtc.compareTo(b.startsAtUtc));
    final past =
        items.where((item) => item.startsAtUtc.isBefore(nowUtc)).toList()
          ..sort((a, b) => b.startsAtUtc.compareTo(a.startsAtUtc));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _group(context, upcoming, past: false),
        SizedBox(height: 24.0.hMax),
        _group(context, past, past: true),
      ],
    );
  }

  Widget _group(
    BuildContext context,
    List<Appointment> items, {
    required bool past,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: EdgeInsets.symmetric(horizontal: 4.0.wMin),
        child: Semantics(
          header: true,
          child: Text(
            past
                ? context.l10n.appointments_past
                : context.l10n.appointments_upcoming,
            style: AppointmentsStyles.text(
              context,
              AppTypography.appointmentsDateHeading,
              color: context.colors.accountSupportingText,
            ),
          ),
        ),
      ),
      SizedBox(height: 8.0.hMax),
      Material(
        key: ValueKey(
          past ? 'appointments-past-group' : 'appointments-upcoming-group',
        ),
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(22.0.r),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0.wMin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (items.isEmpty)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 20.0.hMax),
                  child: Text(
                    past
                        ? context.l10n.appointments_no_past
                        : context.l10n.appointments_no_upcoming,
                    style: AppointmentsStyles.text(
                      context,
                      AppTypography.appointmentsMetadata,
                      color: context.colors.accountSupportingText,
                    ),
                  ),
                ),
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0)
                  Divider(
                    height: 1.0.hMax,
                    thickness: 1.0.hMax,
                    color: context.colors.outline,
                  ),
                AppointmentItem(
                  appointment: items[index],
                  onSelected: () => onSelected(items[index]),
                  listView: true,
                  grouped: true,
                ),
              ],
            ],
          ),
        ),
      ),
    ],
  );
}
