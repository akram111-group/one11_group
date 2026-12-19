import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/citizenship_programme.dart';
import 'citizenship_styles.dart';

class ProgrammeSectionCard extends StatelessWidget {
  const ProgrammeSectionCard({required this.section, super.key});
  final ProgrammeSection section;
  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.all(16.0.wMin),
    decoration: BoxDecoration(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(22.0.wMin),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 40.0.wMin,
              height: 40.0.wMin,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.surface,
                borderRadius: BorderRadius.circular(12.0.wMin),
              ),
              child: CitizenshipStyles.icon(
                CitizenshipStyles.sectionIcon(section.kind),
                size: 22,
                color: context.colors.onSurface,
              ),
            ),
            SizedBox(width: 12.0.wMin),
            Expanded(
              child: Text(
                CitizenshipStyles.label(context, section.title),
                style: CitizenshipStyles.text(
                  context,
                  AppTypography.citizenshipPanelTitle,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 12.0.hMax),
        if (section.description != null)
          Text(
            CitizenshipStyles.label(context, section.description!),
            style: CitizenshipStyles.text(
              context,
              AppTypography.citizenshipPanelBody,
              color: context.colors.secondaryText,
            ),
          ),
        for (var i = 0; i < section.bullets.length; i++) ...[
          if (i > 0) SizedBox(height: 4.0.hMax),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(top: 3.0.hMax),
                child: CitizenshipStyles.icon(
                  CitizenshipStyles.checks(section.kind).elementAtOrNull(i) ??
                      Assets.icons.svg.citizenship.criminalCheck,
                  size: 16,
                  color: context.colors.gold500,
                ),
              ),
              SizedBox(width: 8.0.wMin),
              Expanded(
                child: Text(
                  CitizenshipStyles.label(context, section.bullets[i]),
                  style: CitizenshipStyles.text(
                    context,
                    AppTypography.citizenshipPanelBody,
                    color: context.colors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}

class ProgrammeHighlights extends StatelessWidget {
  const ProgrammeHighlights({required this.highlights, super.key});
  final List<ProgrammeText> highlights;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8.0.wMin,
    runSpacing: 8.0.hMax,
    children: [
      for (final highlight in highlights)
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 12.0.wMin,
            vertical: 6.0.hMax,
          ),
          decoration: BoxDecoration(
            color: context.colors.accountCardSurface,
            borderRadius: BorderRadius.circular(100),
          ),
          child: Text(
            CitizenshipStyles.label(context, highlight),
            style: CitizenshipStyles.text(
              context,
              AppTypography.citizenshipHighlight,
            ),
          ),
        ),
    ],
  );
}
