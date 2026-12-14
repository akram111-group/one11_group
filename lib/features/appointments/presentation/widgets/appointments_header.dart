import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'appointments_styles.dart';

class AppointmentsHeader extends StatelessWidget {
  const AppointmentsHeader({required this.onBook, super.key});
  final VoidCallback onBook;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.fromSTEB(24.0.wMin, 20.0.hMax, 22.0.wMin, 0),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  context.l10n.appointments_title,
                  style: AppointmentsStyles.text(
                    context,
                    AppTypography.appointmentsTitle,
                  ),
                ),
              ),
              SizedBox(height: 4.0.hMax),
              Text(
                context.l10n.appointments_description,
                style: AppointmentsStyles.text(
                  context,
                  AppTypography.appointmentsDescription,
                  color: context.colors.secondaryText,
                ),
              ),
            ],
          ),
        ),
        SizedBox(width: 12.0.wMin),
        IconButton(
          key: const ValueKey('appointments-book'),
          tooltip: context.l10n.appointments_book,
          onPressed: onBook,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          padding: EdgeInsets.all(2.0.wMin),
          icon: Container(
            width: 44.0.wMin,
            height: 44.0.wMin,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.gold500,
            ),
            child: AppointmentsStyles.icon(
              context,
              Assets.icons.svg.appointments.book,
              size: 22,
              color: context.colors.brown950,
            ),
          ),
        ),
      ],
    ),
  );
}
