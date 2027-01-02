import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../widgets/schedule_components.dart';

class AppointmentSubmittedScreen extends StatelessWidget {
  const AppointmentSubmittedScreen({required String this.reference, super.key})
    : details = const [],
      actionLabel = null,
      onClose = null;

  const AppointmentSubmittedScreen.booking({
    required this.details,
    required String this.actionLabel,
    required VoidCallback this.onClose,
    super.key,
  }) : reference = null;

  final String? reference;
  final List<(String, String)> details;
  final String? actionLabel;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = context.colors;
    final close = onClose ?? () => Navigator.pop(context);
    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsetsDirectional.only(start: 16.wMin, end: 20.wMin),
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
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    24.wMin,
                    constraints.maxHeight < 540 ? 24 : 92.hMin,
                    24.wMin,
                    16,
                  ),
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
                        reference == null
                            ? l.booking_pending_hint
                            : l.schedule_thanks,
                        textAlign: TextAlign.center,
                        style: ScheduleStyles.text(
                          context,
                          AppTypography.portalDescription.copyWith(
                            fontSize: 14,
                            height: 20 / 13,
                          ),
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
                        child: Column(
                          spacing: 10,
                          children: [
                            if (reference case final number?)
                              _SummaryRow(
                                l.schedule_reference,
                                number,
                                selectable: true,
                              ),
                            for (final (label, value) in details)
                              _SummaryRow(label, value),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ScheduleFooter(
              viewLabel: actionLabel ?? l.schedule_view,
              onTap: close,
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow(this.label, this.value, {this.selectable = false});
  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final valueStyle = ScheduleStyles.text(
      context,
      ScheduleStyles.button.copyWith(fontSize: 15),
    );
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: ScheduleStyles.text(
              context,
              ScheduleStyles.input.copyWith(fontSize: 13.5),
              color: context.colors.secondaryText,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: selectable
                ? SelectableText(
                    value,
                    textDirection: TextDirection.ltr,
                    style: valueStyle,
                  )
                : Text(value, textAlign: TextAlign.end, style: valueStyle),
          ),
        ),
      ],
    );
  }
}
