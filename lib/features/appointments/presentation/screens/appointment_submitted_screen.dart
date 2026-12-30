import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../widgets/schedule_components.dart';

class AppointmentSubmittedScreen extends StatelessWidget {
  const AppointmentSubmittedScreen({required this.reference, super.key});
  final String reference;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = context.colors;
    void close() => Navigator.pop(context);
    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.wMin),
              child: Row(
                children: [
                  ScheduleCircle(confirmation: true, onTap: close),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: colors.gold500,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  TextButton(
                    onPressed: close,
                    style: TextButton.styleFrom(
                      backgroundColor: colors.accountCardSurface,
                      foregroundColor: colors.onSurface,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      l.intake_done,
                      style: ScheduleStyles.text(context, ScheduleStyles.label),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(24.wMin, 92.hMin, 24.wMin, 16),
                child: Column(
                  children: [
                    Container(
                      width: 90.wMin,
                      height: 90.wMin,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.gold500,
                      ),
                      alignment: Alignment.center,
                      child: BaseSvgIcon(
                        asset: ScheduleStyles.icons.scheduleCheck,
                        sourceSize: const Size.square(40),
                        size: 43,
                        color: colors.brown950,
                      ),
                    ),
                    const SizedBox(height: 11),
                    Text(
                      l.schedule_submitted,
                      textAlign: TextAlign.center,
                      style: ScheduleStyles.text(
                        context,
                        AppTypography.portalTitle.copyWith(
                          height: 1.5,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                    const SizedBox(height: 11),
                    Text(
                      l.schedule_thanks,
                      textAlign: TextAlign.center,
                      style: ScheduleStyles.text(
                        context,
                        AppTypography.portalDescription.copyWith(fontSize: 14),
                        color: colors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: 11),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: 15,
                      ),
                      decoration: BoxDecoration(
                        color: colors.accountCardSurface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.schedule_reference,
                              style: ScheduleStyles.text(
                                context,
                                ScheduleStyles.input,
                                color: colors.secondaryText,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Align(
                              alignment: AlignmentDirectional.centerEnd,
                              child: SelectableText(
                                reference,
                                textDirection: TextDirection.ltr,
                                style: ScheduleStyles.text(
                                  context,
                                  ScheduleStyles.button.copyWith(fontSize: 15),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Figma's View Application interaction returns to the appointment calendar.
            ScheduleFooter(view: true, onTap: close),
          ],
        ),
      ),
    );
  }
}
