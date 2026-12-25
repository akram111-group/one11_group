import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/citizenship_programme.dart';
import 'citizenship_styles.dart';

class CountrySummary extends StatelessWidget {
  const CountrySummary({required this.country, super.key});
  final CitizenshipCountry country;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        context.l10n.home_citizenship,
        style: CitizenshipStyles.text(
          context,
          AppTypography.citizenshipKicker,
          color: context.colors.accountSupportingText,
        ),
      ),
      SizedBox(height: 4.0.hMax),
      Text(
        '${country.flag} ${CitizenshipStyles.label(context, country.name)}',
        style: CitizenshipStyles.text(context, AppTypography.citizenshipTitle),
      ),
      SizedBox(height: 16.0.hMax),
      if (country.hasMetrics)
        LayoutBuilder(
          builder: (context, bounds) {
            final a = Assets.icons.svg.citizenship;
            final metrics = [
              (
                a.minimumMetric,
                context.l10n.citizenship_from,
                CitizenshipStyles.amount(context, country.minimumInvestment!),
              ),
              (
                a.timelineMetric,
                context.l10n.citizenship_timeline,
                CitizenshipStyles.label(context, country.timeline!),
              ),
              (
                a.travelMetric,
                context.l10n.citizenship_visa_free,
                context.l10n.citizenship_country_count(
                  CitizenshipStyles.number(context, country.visaFreeCountries!),
                ),
              ),
            ];
            final stacked =
                bounds.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(13.5) > 20;
            Widget metric((SvgGenImage, String, String) item) => Container(
              constraints: BoxConstraints(minHeight: stacked ? 0 : 102.0.hMax),
              decoration: BoxDecoration(
                color: context.colors.accountCardSurface,
                borderRadius: BorderRadius.circular(16.0.wMin),
              ),
              padding: EdgeInsets.all(12.0.wMin),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CitizenshipStyles.icon(
                    item.$1,
                    size: 20,
                    color: context.colors.gold500,
                  ),
                  SizedBox(height: 8.0.hMax),
                  Text(
                    item.$2,
                    style: CitizenshipStyles.text(
                      context,
                      AppTypography.citizenshipMetricCaption,
                      color: context.colors.accountSupportingText,
                    ),
                  ),
                  Text(
                    item.$3,
                    style: CitizenshipStyles.text(
                      context,
                      AppTypography.citizenshipMetricValue,
                    ),
                  ),
                ],
              ),
            );
            return stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < metrics.length; i++) ...[
                        if (i > 0) SizedBox(height: 8.0.hMax),
                        metric(metrics[i]),
                      ],
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < metrics.length; i++) ...[
                          if (i > 0) SizedBox(width: 8.0.wMin),
                          Expanded(child: metric(metrics[i])),
                        ],
                      ],
                    ),
                  );
          },
        ),
    ],
  );
}

class CountryTabs extends StatelessWidget {
  const CountryTabs({
    this.showDetails = false,
    required this.selected,
    required this.onChanged,
    super.key,
  });
  final CitizenshipTab selected;
  final bool showDetails;
  final ValueChanged<CitizenshipTab> onChanged;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final labels = [
        context.l10n.citizenship_overview,
        showDetails
            ? context.l10n.programme_details
            : context.l10n.citizenship_steps,
        context.l10n.citizenship_documents,
      ];
      final style = CitizenshipStyles.text(
        context,
        AppTypography.citizenshipTab,
      );
      final inset = 3.0.wMin;
      final width = (bounds.maxWidth - inset * 2) / labels.length;
      var labelHeight = 0.0;
      for (final label in labels) {
        final painter = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: math.max(1, width - 8.0.wMin - 2));
        labelHeight = math.max(labelHeight, painter.height);
        painter.dispose();
      }
      final contentHeight = math.max(36.0.hMax, labelHeight + 12.0.hMax + 2);
      final barHeight = contentHeight + 6.0.hMax;
      final hitHeight = math.max(48.0.hMax, barHeight);
      return SizedBox(
        height: hitHeight,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              height: barHeight,
              decoration: BoxDecoration(
                color: context.colors.accountCardSurface,
                borderRadius: BorderRadius.circular(100),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: inset),
              child: Row(
                children: [
                  for (final tab in CitizenshipTab.values)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: tab == selected,
                        child: InkWell(
                          key: ValueKey('citizenship-tab-${tab.name}'),
                          onTap: () => onChanged(tab),
                          borderRadius: BorderRadius.circular(100),
                          child: Center(
                            child: Container(
                              width: double.infinity,
                              height: contentHeight,
                              padding: EdgeInsets.symmetric(
                                horizontal: 4.0.wMin,
                                vertical: 6.0.hMax,
                              ),
                              decoration: BoxDecoration(
                                color: tab == selected
                                    ? context.colors.surface
                                    : context.colors.blackAlpha0,
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                  color: tab == selected
                                      ? context.colors.outline
                                      : context.colors.blackAlpha0,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                labels[tab.index],
                                textAlign: TextAlign.center,
                                style: style.copyWith(
                                  color: tab == selected
                                      ? context.colors.onSurface
                                      : context.colors.accountSupportingText,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class BeforeYouApply extends StatelessWidget {
  const BeforeYouApply({
    required this.tab,
    required this.onQualify,
    required this.onEstimate,
    super.key,
  });
  final CitizenshipTab tab;
  final VoidCallback onQualify, onEstimate;
  @override
  Widget build(BuildContext context) {
    final icons = CitizenshipStyles.actions(tab);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.citizenship_before_apply,
          style: CitizenshipStyles.text(
            context,
            AppTypography.citizenshipSection,
          ),
        ),
        SizedBox(height: 12.0.hMax),
        LayoutBuilder(
          builder: (context, bounds) {
            final cards = [
              _BeforeApplyCard(
                label: context.l10n.citizenship_qualify,
                icon: icons.$1,
                onPressed: onQualify,
                actionKey: 'citizenship-qualify',
              ),
              _BeforeApplyCard(
                label: context.l10n.citizenship_estimate,
                icon: icons.$2,
                onPressed: onEstimate,
                actionKey: 'citizenship-estimate',
              ),
            ];
            return bounds.maxWidth < 280 ||
                    MediaQuery.textScalerOf(context).scale(13) > 22
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      cards.first,
                      SizedBox(height: 12.0.hMax),
                      cards.last,
                    ],
                  )
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: cards.first),
                        SizedBox(width: 12.0.wMin),
                        Expanded(child: cards.last),
                      ],
                    ),
                  );
          },
        ),
      ],
    );
  }
}

class _BeforeApplyCard extends StatelessWidget {
  const _BeforeApplyCard({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.actionKey,
  });
  final String label, actionKey;
  final SvgGenImage icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.accountCardSurface,
    borderRadius: BorderRadius.circular(22.0.wMin),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      key: ValueKey(actionKey),
      onTap: onPressed,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 12.0.wMin,
          vertical: 20.0.hMax,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 56.0.wMin,
              height: 56.0.wMin,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.gold500,
                shape: BoxShape.circle,
              ),
              child: CitizenshipStyles.icon(
                icon,
                size: 26,
                color: context.colors.brown950,
              ),
            ),
            SizedBox(height: 10.0.hMax),
            Text(
              label,
              textAlign: TextAlign.center,
              style: CitizenshipStyles.text(
                context,
                AppTypography.applicationsFactValue,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
