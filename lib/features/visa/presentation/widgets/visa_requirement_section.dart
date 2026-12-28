import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/visa_requirements.dart';
import 'visa_styles.dart';

class VisaRequirementSectionCard extends StatelessWidget {
  const VisaRequirementSectionCard({
    required this.section,
    required this.onLink,
    super.key,
  });
  final VisaRequirementSection section;
  final ValueChanged<Uri>? onLink;
  SvgGenImage asset(VisaRequirementIcon icon) => switch (icon) {
    VisaRequirementIcon.visa => Assets.icons.svg.visa.visaRequirement,
    VisaRequirementIcon.online => Assets.icons.svg.visa.online,
    VisaRequirementIcon.exemption => Assets.icons.svg.visa.residentExemption,
    VisaRequirementIcon.document => Assets.icons.svg.visa.travelDocument,
    VisaRequirementIcon.arrival => Assets.icons.svg.visa.arrival,
    VisaRequirementIcon.health => Assets.icons.svg.visa.health,
    VisaRequirementIcon.prevention => Assets.icons.svg.visa.prevention,
  };
  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final light = context.theme.brightness == Brightness.light;
    return Container(
      key: ValueKey('visa-section-${section.id}'),
      decoration: BoxDecoration(
        color: light
            ? context.colors.surface
            : context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(22.0.r),
      ),
      padding: EdgeInsets.all(20.0.wMin),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              section.title.label(rtl),
              style: VisaStyles.text(context, AppTypography.visaSectionTitle),
            ),
          ),
          for (final item in section.items) ...[
            SizedBox(height: 16.0.hMax),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40.0.wMin,
                  height: 40.0.wMin,
                  decoration: BoxDecoration(
                    color: context.colors.homeSelectedSurface,
                    borderRadius: BorderRadius.circular(12.0.r),
                  ),
                  child: Center(
                    child: VisaStyles.icon(
                      context,
                      asset(item.icon),
                      size: 22,
                      color: light
                          ? context.colors.warmGray800
                          : context.colors.homeSelectedForeground,
                    ),
                  ),
                ),
                SizedBox(width: 14.0.wMin),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (item.title.label(rtl) !=
                          section.title.label(rtl)) ...[
                        Text(
                          item.title.label(rtl),
                          style: VisaStyles.text(
                            context,
                            AppTypography.visaRequirementTitle,
                          ),
                        ),
                        SizedBox(height: 2.0.hMax),
                      ],
                      Text(
                        item.description.label(rtl),
                        style: VisaStyles.text(
                          context,
                          AppTypography.visaRequirementBody,
                          color: VisaStyles.resultMuted(context),
                        ),
                      ),
                      if (item.link case final Uri link)
                        if (item.linkLabel case final label?)
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton(
                              key: ValueKey('visa-link-${item.id}'),
                              onPressed: onLink == null
                                  ? null
                                  : () => onLink!(link),
                              style: TextButton.styleFrom(
                                minimumSize: Size(0, 28.8.hMax),
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                padding: EdgeInsets.only(top: 8.0.hMax),
                                foregroundColor: context.colors.onSurface,
                                textStyle: VisaStyles.text(
                                  context,
                                  AppTypography.visaResultLink,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      label.label(rtl),
                                      style: const TextStyle(
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: 6.0.wMin),
                                  VisaStyles.icon(
                                    context,
                                    Assets.icons.svg.visa.external,
                                    size: 13,
                                    color: context.colors.onSurface,
                                  ),
                                ],
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
