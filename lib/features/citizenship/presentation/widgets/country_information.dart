import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/citizenship_programme.dart';
import 'citizenship_styles.dart';

class CountryOverviewBody extends StatelessWidget {
  const CountryOverviewBody({required this.information, super.key});
  final CountryInformation information;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        CitizenshipStyles.label(context, information.description),
        style: CitizenshipStyles.text(
          context,
          AppTypography.citizenshipDescription,
          color: context.colors.secondaryText,
        ),
      ),
      SizedBox(height: 20.0.hMax),
      LayoutBuilder(
        builder: (context, bounds) {
          final columns =
              bounds.maxWidth < 280 ||
                  MediaQuery.textScalerOf(context).scale(13) > 21
              ? 1
              : 2;
          final width = (bounds.maxWidth - (columns - 1) * 8.0.wMin) / columns;
          return Wrap(
            spacing: 8.0.wMin,
            runSpacing: 8.0.hMax,
            children: [
              for (final fact in information.facts)
                SizedBox(
                  width: width,
                  child: _CountryFact(fact: fact),
                ),
            ],
          );
        },
      ),
      SizedBox(height: 24.0.hMax),
      Text(
        context.l10n.citizenship_investment,
        style: CitizenshipStyles.text(
          context,
          AppTypography.citizenshipSection,
        ),
      ),
      SizedBox(height: 12.0.hMax),
      for (var i = 0; i < information.investments.length; i++) ...[
        if (i > 0) SizedBox(height: 12.0.hMax),
        _Investment(option: information.investments[i]),
      ],
      SizedBox(height: 24.0.hMax),
      Text(
        context.l10n.citizenship_eligibility,
        style: CitizenshipStyles.text(
          context,
          AppTypography.citizenshipSection,
        ),
      ),
      SizedBox(height: 8.0.hMax),
      for (var i = 0; i < information.eligibility.length; i++) ...[
        if (i > 0) SizedBox(height: 6.0.hMax),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.only(top: 2.0.hMax),
              child: CitizenshipStyles.icon(
                [
                      Assets.icons.svg.citizenship.adultCheck,
                      Assets.icons.svg.citizenship.sourceCheck,
                      Assets.icons.svg.citizenship.dependantsCheck,
                      Assets.icons.svg.citizenship.residencyCheck,
                    ].elementAtOrNull(i) ??
                    Assets.icons.svg.citizenship.residencyCheck,
                size: 16,
                color: context.colors.gold500,
              ),
            ),
            SizedBox(width: 8.0.wMin),
            Expanded(
              child: Text(
                CitizenshipStyles.label(context, information.eligibility[i]),
                style: CitizenshipStyles.text(
                  context,
                  AppTypography.citizenshipBody,
                  color: context.colors.secondaryText,
                ),
              ),
            ),
          ],
        ),
      ],
    ],
  );
}

class _CountryFact extends StatelessWidget {
  const _CountryFact({required this.fact});
  final CountryFact fact;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(12.0.wMin),
    ),
    padding: EdgeInsets.symmetric(horizontal: 12.0.wMin, vertical: 10.0.hMax),
    child: Row(
      children: [
        CitizenshipStyles.icon(
          CitizenshipStyles.factIcon(fact.kind),
          size: 18,
          color: context.colors.accountSupportingText,
        ),
        SizedBox(width: 10.0.wMin),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                CitizenshipStyles.label(context, fact.title),
                style: CitizenshipStyles.text(
                  context,
                  AppTypography.citizenshipFactCaption,
                  color: context.colors.accountSupportingText,
                ),
              ),
              Text(
                CitizenshipStyles.label(context, fact.value),
                style: CitizenshipStyles.text(
                  context,
                  AppTypography.citizenshipFactValue,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Investment extends StatelessWidget {
  const _Investment({required this.option});
  final InvestmentOption option;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 40.0.wMin,
        height: 40.0.wMin,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: context.colors.warningContainer,
          borderRadius: BorderRadius.circular(12.0.wMin),
        ),
        child: CitizenshipStyles.icon(
          CitizenshipStyles.investmentIcon(option.kind),
          size: 22,
          color: context.colors.onSurface,
        ),
      ),
      SizedBox(width: 12.0.wMin),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              CitizenshipStyles.label(context, option.title),
              style: CitizenshipStyles.text(
                context,
                AppTypography.citizenshipInvestmentTitle,
              ),
            ),
            Text(
              CitizenshipStyles.label(context, option.description),
              style: CitizenshipStyles.text(
                context,
                AppTypography.citizenshipSupporting,
                color: context.colors.accountSupportingText,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}

class CountrySteps extends StatelessWidget {
  const CountrySteps({required this.steps, super.key});
  final List<ProgrammeStep> steps;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < steps.length; i++)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 28.0.wMin,
                child: Column(
                  children: [
                    Container(
                      width: 28.0.wMin,
                      height: 28.0.wMin,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.colors.gold500,
                      ),
                      child: FittedBox(
                        child: Text(
                          CitizenshipStyles.number(context, i + 1),
                          style: CitizenshipStyles.text(
                            context,
                            AppTypography.citizenshipStepTiming,
                            color: context.colors.brown950,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (i < steps.length - 1)
                      Expanded(
                        child: Container(
                          width: 2.0.wMin,
                          color: context.colors.outline,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: 8.0.wMin),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(
                    bottom: i < steps.length - 1 ? 20.0.hMax : 0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        CitizenshipStyles.label(context, steps[i].title),
                        style: CitizenshipStyles.text(
                          context,
                          AppTypography.citizenshipStepTitle,
                        ),
                      ),
                      Text(
                        CitizenshipStyles.label(context, steps[i].timing),
                        style: CitizenshipStyles.text(
                          context,
                          AppTypography.citizenshipStepTiming,
                          color: context.colors.accountSupportingText,
                        ),
                      ),
                      SizedBox(height: 4.0.hMax),
                      Text(
                        CitizenshipStyles.label(context, steps[i].description),
                        style: CitizenshipStyles.text(
                          context,
                          AppTypography.citizenshipStepBody,
                          color: context.colors.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class CountryDocuments extends StatelessWidget {
  const CountryDocuments({required this.documents, super.key});
  final List<ProgrammeDocument> documents;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        context.l10n.citizenship_documents_intro,
        style: CitizenshipStyles.text(
          context,
          AppTypography.citizenshipBody,
          color: context.colors.secondaryText,
        ),
      ),
      SizedBox(height: 16.0.hMax),
      Container(
        padding: EdgeInsets.symmetric(
          horizontal: 16.0.wMin,
          vertical: 4.0.hMax,
        ),
        decoration: BoxDecoration(
          color: context.colors.accountCardSurface,
          borderRadius: BorderRadius.circular(22.0.wMin),
        ),
        child: Column(
          children: [
            for (var i = 0; i < documents.length; i++)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12.0.hMax),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 32.0.wMin,
                      height: 32.0.wMin,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: context.colors.surface,
                        shape: BoxShape.circle,
                      ),
                      child: FittedBox(
                        child: Text(
                          CitizenshipStyles.number(context, i + 1),
                          style: CitizenshipStyles.text(
                            context,
                            AppTypography.citizenshipFactValue,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 14.0.wMin),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            CitizenshipStyles.label(
                              context,
                              documents[i].title,
                            ),
                            style: CitizenshipStyles.text(
                              context,
                              AppTypography.citizenshipDocumentTitle,
                            ),
                          ),
                          Text(
                            CitizenshipStyles.label(
                              context,
                              documents[i].description,
                            ),
                            style: CitizenshipStyles.text(
                              context,
                              AppTypography.citizenshipDocumentCaption,
                              color: context.colors.accountSupportingText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
