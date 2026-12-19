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
      color: context.colors.accountSupportingText,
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
            money(context, estimate.totalMinor),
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
          context.l10n.calculator_result_timing(
            request.household.total,
            estimate.minimumMonths,
            estimate.maximumMonths,
          ),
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
                child: Column(
                  children: [
                    row(
                      context,
                      icon: Assets.icons.svg.calculator.resultInvestment,
                      title: context.l10n.calculator_result_investment,
                      description:
                          context.l10n.calculator_result_investment_description,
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
                      description:
                          context.l10n.calculator_result_fees_description,
                      amount: estimate.feesMinor,
                    ),
                  ],
                ),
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
              color: context.colors.accountSupportingText,
            ),
          ),
        ),
      ],
    );
  }
}
