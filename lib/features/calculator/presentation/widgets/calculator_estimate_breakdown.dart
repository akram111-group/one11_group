import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart' show NumberFormat;
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/calculator_estimate.dart';
import '../../domain/entities/calculator_household.dart';
import 'calculator_styles.dart';

class CalculatorEstimateBreakdown extends StatelessWidget {
  const CalculatorEstimateBreakdown({
    required this.estimate,
    required this.request,
    super.key,
  });
  final CalculatorCostEstimate estimate;
  final CalculatorEstimateRequest request;
  String money(BuildContext context, int minor) {
    final formatted = NumberFormat.simpleCurrency(
      locale: 'en_US',
      name: estimate.currency,
      decimalDigits: minor % 100 == 0 ? 0 : 2,
    ).format(minor / 100);
    return Directionality.of(context) == TextDirection.rtl
        ? '\u2066$formatted\u2069'
        : formatted;
  }

  Widget row(
    BuildContext context, {
    required SvgGenImage icon,
    required String title,
    required String description,
    required int amount,
  }) {
    final figure = Text(
      money(context, amount),
      style: CalculatorStyles.text(
        context,
        AppTypography.calculatorResultRowAmount,
      ),
    );
    final titleWidget = Text(
      title,
      style: CalculatorStyles.text(
        context,
        AppTypography.calculatorResultRowTitle,
      ),
    );
    final descriptionStyle = CalculatorStyles.text(
      context,
      AppTypography.calculatorResultRowDescription,
      color: CalculatorStyles.muted(context),
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.0.wMin, vertical: 14.0.hMax),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 44.0.wMin,
            height: 44.0.wMin,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.colors.surface,
            ),
            child: Center(
              child: CalculatorStyles.icon(
                context,
                icon,
                size: 24,
                color: context.colors.secondaryText,
              ),
            ),
          ),
          SizedBox(width: 14.0.wMin),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final stack =
                    constraints.maxWidth < 220 ||
                    MediaQuery.textScalerOf(context).scale(15.0.spMin) > 20;
                if (stack) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      titleWidget,
                      Text(description, style: descriptionStyle),
                      SizedBox(height: 4.0.hMax),
                      figure,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          titleWidget,
                          Text(
                            description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: descriptionStyle,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 8.0.wMin),
                    figure,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _EstimateCard(
      total: money(context, estimate.totalMinor),
      summary: context.l10n.calculator_result_timing(
        request.household.total,
        estimate.minimumMonths,
        estimate.maximumMonths,
      ),
      rows: [
        row(
          context,
          icon: Assets.icons.svg.calculator.resultInvestment,
          title: context.l10n.calculator_result_investment,
          description: context.l10n.calculator_result_investment_description,
          amount: estimate.investmentMinor,
        ),
        row(
          context,
          icon: Assets.icons.svg.calculator.resultFamily,
          title: context.l10n.calculator_result_family,
          description: context.l10n.calculator_result_dependants(
            request.household.total - 1,
          ),
          amount: estimate.familyMinor,
        ),
        row(
          context,
          icon: Assets.icons.svg.calculator.resultFees,
          title: context.l10n.calculator_result_fees,
          description: context.l10n.calculator_result_fees_description,
          amount: estimate.feesMinor,
        ),
      ],
    );
  }
}

class _EstimateCard extends StatelessWidget {
  const _EstimateCard({
    required this.total,
    required this.summary,
    required this.rows,
  });
  final String total, summary;
  final List<Widget> rows;
  @override
  Widget build(BuildContext context) {
    final fixedInk = AppColors.light.onSurface;
    final icon = Container(
      width: 64.0.wMin,
      height: 64.0.wMin,
      decoration: BoxDecoration(
        color: context.colors.gold100,
        borderRadius: BorderRadius.circular(20.0.r),
      ),
      child: Center(
        child: CalculatorStyles.icon(
          context,
          Assets.icons.svg.calculator.resultTotal,
          size: 36,
          color: AppColors.light.secondaryText,
        ),
      ),
    );
    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.calculator_result_total,
          style: CalculatorStyles.text(
            context,
            AppTypography.calculatorResultCaption,
            color: context.colors.brown950,
          ),
        ),
        SizedBox(height: 2.0.hMax),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            total,
            textDirection: TextDirection.ltr,
            key: const ValueKey('calculator-estimate-total'),
            style: CalculatorStyles.text(
              context,
              AppTypography.calculatorResultAmount,
              color: fixedInk,
            ),
          ),
        ),
        SizedBox(height: 6.0.hMax),
        Text(
          summary,
          style: CalculatorStyles.text(
            context,
            AppTypography.calculatorResultCaption,
            color: AppColors.light.secondaryText,
          ),
        ),
      ],
    );
    final header = LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 280 ||
            MediaQuery.textScalerOf(context).scale(36.0.spMin) > 48) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              icon,
              SizedBox(height: 12.0.hMax),
              details,
            ],
          );
        }
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            SizedBox(width: 16.0.wMin),
            Flexible(
              child: SizedBox(width: 196.0.wMin, child: details),
            ),
          ],
        );
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: context.colors.gold500,
            borderRadius: BorderRadius.circular(18.2.r),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(
                  12.0.wMin,
                  10.7.hMax,
                  12.0.wMin,
                  20.0.hMax,
                ),
                child: header,
              ),
              Container(
                decoration: BoxDecoration(
                  color: context.colors.accountCardSurface,
                  borderRadius: BorderRadius.circular(16.0.r),
                ),
                child: Column(children: rows),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(4.0.wMin, 8.0.hMax, 4.0.wMin, 0),
          child: Text(
            context.l10n.calculator_result_disclaimer,
            textAlign: TextAlign.center,
            style: CalculatorStyles.text(
              context,
              AppTypography.calculatorResultDisclaimer,
              color: CalculatorStyles.muted(context),
            ),
          ),
        ),
      ],
    );
  }
}

/// The server quotes each investment option separately. Amounts and line
/// items are already formatted and must never be added together locally.
class CalculatorQuoteBreakdown extends StatelessWidget {
  const CalculatorQuoteBreakdown({
    required this.request,
    required this.quote,
    required this.index,
    required this.onSelected,
    this.showProgramme = true,
    super.key,
  });
  final CalculatorEstimateRequest request;
  final ProgrammeQuote quote;
  final int index;
  final ValueChanged<int> onSelected;
  final bool showProgramme;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final cost = quote.costs[index];
    final lines = rtl ? cost.arabicLines : cost.lines;
    final label = CalculatorStyles.text(
      context,
      AppTypography.calculatorResultRowTitle,
    );
    String option(ProgrammeCost item) => rtl ? item.arabicName : item.name;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showProgramme) ...[
          Text(request.applicant.programme.label(rtl), style: label),
          SizedBox(height: 8.0.hMax),
        ],
        if (quote.costs.length > 1)
          DropdownButtonFormField<int>(
            key: const ValueKey('calculator-cost-option'),
            initialValue: index,
            isExpanded: true,
            itemHeight: null,
            style: label,
            icon: RotatedBox(
              quarterTurns: 1,
              child: CalculatorStyles.icon(
                context,
                Assets.icons.svg.calculator.nationalityChevron,
                size: 16,
                color: CalculatorStyles.muted(context),
              ),
            ),
            decoration: InputDecoration(
              labelText: context.l10n.calc_live_cost,
              filled: true,
              fillColor: context.colors.accountCardSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14.r),
                borderSide: BorderSide.none,
              ),
            ),
            items: [
              for (var i = 0; i < quote.costs.length; i++)
                DropdownMenuItem(value: i, child: Text(option(quote.costs[i]))),
            ],
            onChanged: (value) {
              if (value != null) onSelected(value);
            },
          )
        else
          Text(
            option(cost),
            style: CalculatorStyles.text(
              context,
              AppTypography.calculatorResultHeader,
              color: context.colors.secondaryText,
            ),
          ),
        SizedBox(height: 16.0.hMax),
        _EstimateCard(
          total: cost.cost,
          summary: context.l10n.calculator_family_total(
            request.household.total,
          ),
          rows: [for (final line in lines) _QuoteLine(line)],
        ),
      ],
    );
  }
}

class _QuoteLine extends StatelessWidget {
  const _QuoteLine(this.line);
  final String line;

  // Separate the trailing USD text for layout only. Other text stays intact.
  static final _usd = RegExp(r'^(.+):\s*(\$[\d,.]+)$');
  @override
  Widget build(BuildContext context) {
    final parts = _usd.firstMatch(line);
    final title = CalculatorStyles.text(
      context,
      AppTypography.calculatorResultRowTitle,
    );
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: 16.0.wMin,
        vertical: (parts == null ? 12.0 : 8.0).hMax,
      ),
      child: parts == null
          ? Row(
              children: [
                CircleAvatar(
                  radius: 22.0.wMin,
                  backgroundColor: context.colors.surface,
                  child: CalculatorStyles.icon(
                    context,
                    Assets.icons.svg.calculator.resultFees,
                    size: 24,
                    color: context.colors.secondaryText,
                  ),
                ),
                SizedBox(width: 14.0.wMin),
                Expanded(child: Text(line, style: title)),
              ],
            )
          : LayoutBuilder(
              builder: (context, bounds) {
                final label = Text(
                  parts[1]!,
                  style: CalculatorStyles.text(
                    context,
                    AppTypography.calculatorResultCaption,
                    color: context.colors.secondaryText,
                  ),
                );
                final amount = Text(
                  parts[2]!,
                  textDirection: TextDirection.ltr,
                  style: CalculatorStyles.text(
                    context,
                    AppTypography.calculatorResultRowAmount,
                  ),
                );
                if (bounds.maxWidth < 270 ||
                    MediaQuery.textScalerOf(context).scale(15) > 19 ||
                    parts[2]!.length > 15) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [label, amount],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: label),
                    SizedBox(width: 8.0.wMin),
                    amount,
                  ],
                );
              },
            ),
    );
  }
}
