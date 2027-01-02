import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../blocs/calculator_applicant/calculator_applicant_bloc.dart';
import 'calculator_nationality_field.dart';
import 'calculator_styles.dart';

class CalculatorApplicantFields extends StatelessWidget {
  const CalculatorApplicantFields({
    required this.data,
    required this.onNationality,
    required this.onAge,
    this.enabled = true,
    super.key,
  });
  final CalculatorApplicantSelection data;
  final ValueChanged<String> onNationality;
  final ValueChanged<int> onAge;
  final bool enabled;
  @override
  Widget build(BuildContext context) {
    Widget ageButton(bool plus) => IconButton(
      key: ValueKey(plus ? 'calculator-age-plus' : 'calculator-age-minus'),
      tooltip: plus
          ? context.l10n.calculator_age_increase
          : context.l10n.calculator_age_decrease,
      onPressed:
          enabled &&
              (plus
                  ? data.draft.age < data.options.maximumAge
                  : data.draft.age > data.options.minimumAge)
          ? () => onAge(plus ? 1 : -1)
          : null,
      style: IconButton.styleFrom(
        backgroundColor: plus ? context.colors.gold500 : context.colors.surface,
        disabledBackgroundColor: context.colors.accountCardSurface,
        minimumSize: Size(56.0.wMin.clamp(48, 56), 56.0.wMin.clamp(48, 56)),
        padding: EdgeInsets.all(16.0.wMin),
      ),
      icon: CalculatorStyles.icon(
        context,
        plus
            ? Assets.icons.svg.calculator.agePlus
            : Assets.icons.svg.calculator.ageMinus,
        size: 22,
        color: plus ? context.colors.brown950 : context.colors.onSurface,
      ),
    );
    final age = Semantics(
      liveRegion: true,
      label: context.l10n.calculator_your_age,
      child: Text(
        '${data.draft.age}',
        key: const ValueKey('calculator-age'),
        style: CalculatorStyles.text(context, AppTypography.calculatorAge),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CalculatorNationalityField(
          fieldId: 'calculator-nationality',
          nationalities: data.options.nationalities,
          selected: data.nationality,
          enabled: enabled,
          onSelected: (choice) => onNationality(choice.id),
        ),
        SizedBox(height: 12.0.hMax),
        Container(
          decoration: BoxDecoration(
            color: context.colors.accountCardSurface,
            borderRadius: BorderRadius.circular(16.0.r),
          ),
          padding: EdgeInsets.fromLTRB(
            20.0.wMin,
            20.0.hMax,
            20.0.wMin,
            36.5.hMax,
          ),
          child: Column(
            children: [
              Text(
                context.l10n.calculator_your_age,
                style: CalculatorStyles.text(
                  context,
                  AppTypography.calculatorAgeLabel,
                  color: CalculatorStyles.muted(context),
                ),
              ),
              SizedBox(height: 12.0.hMax),
              LayoutBuilder(
                builder: (context, constraints) {
                  final large =
                      MediaQuery.textScalerOf(context).scale(48.0.spMin) > 72;
                  if (large) {
                    return Column(
                      children: [
                        age,
                        SizedBox(height: 12.0.hMax),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [ageButton(false), ageButton(true)],
                        ),
                      ],
                    );
                  }
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      ageButton(false),
                      Flexible(child: age),
                      ageButton(true),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
