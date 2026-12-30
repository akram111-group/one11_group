import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'appointments_styles.dart';

class AppointmentsViewTabs extends StatelessWidget {
  const AppointmentsViewTabs({
    required this.onChanged,
    required this.listView,
    super.key,
  });
  final ValueChanged<bool> onChanged;
  final bool listView;
  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Stack(
      children: [
        Positioned.fill(
          top: 2.0.hMax,
          bottom: 2.0.hMax,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.accountCardSurface,
              borderRadius: BorderRadius.circular(999.0.r),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final calendar in [true, false])
              Expanded(
                child: Semantics(
                  selected: calendar != listView,
                  button: true,
                  label: calendar
                      ? context.l10n.appointments_calendar
                      : context.l10n.appointments_list,
                  excludeSemantics: true,
                  onTap: () => onChanged(!calendar),
                  child: InkWell(
                    splashFactory: NoSplash.splashFactory,
                    key: ValueKey(
                      calendar
                          ? 'appointments-calendar-tab'
                          : 'appointments-list-tab',
                    ),
                    onTap: () => onChanged(!calendar),
                    borderRadius: BorderRadius.circular(999.0.r),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: EdgeInsetsDirectional.fromSTEB(
                          calendar ? 4.0.wMin : 0,
                          6.0.hMax,
                          calendar ? 0 : 4.0.wMin,
                          6.0.hMax,
                        ),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 8.0.wMin,
                            vertical: 8.0.hMax,
                          ),
                          decoration: calendar != listView
                              ? BoxDecoration(
                                  color: context.colors.surface,
                                  borderRadius: BorderRadius.circular(999.0.r),
                                  boxShadow: [
                                    BoxShadow(
                                      color: context.colors.blackAlpha10,
                                      offset: Offset(0, 1.0.hMax),
                                      blurRadius: 3.0.r,
                                    ),
                                  ],
                                )
                              : null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AppointmentsStyles.icon(
                                context,
                                calendar
                                    ? (listView
                                          ? Assets
                                                .icons
                                                .svg
                                                .appointments
                                                .calendarInactive
                                          : Assets
                                                .icons
                                                .svg
                                                .appointments
                                                .calendar)
                                    : (listView
                                          ? Assets
                                                .icons
                                                .svg
                                                .appointments
                                                .listActive
                                          : Assets.icons.svg.appointments.list),
                                color: calendar != listView
                                    ? context.colors.onSurface
                                    : context.colors.portalSupportingText,
                              ),
                              SizedBox(width: 6.0.wMin),
                              Flexible(
                                child: Text(
                                  calendar
                                      ? context.l10n.appointments_calendar
                                      : context.l10n.appointments_list,
                                  textAlign: TextAlign.center,
                                  style: AppointmentsStyles.text(
                                    context,
                                    AppTypography.portalFilter,
                                    color: calendar != listView
                                        ? context.colors.onSurface
                                        : context.colors.portalSupportingText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
