import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/dropdowns/searchable_option_list.dart';
import '../../domain/entities/calculator_applicant.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../blocs/calculator_applicant/calculator_applicant_bloc.dart';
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
  Future<void> _choose(BuildContext context) async {
    final id = await BaseSheet.show<String>(
      context,
      useRootNavigator: true,
      scrollable: false,
      builder: (context) => SearchableOptionList<CalculatorNationality>(
        items: data.options.nationalities,
        searchTerms: (item) => [
          item.name,
          item.arabicName,
          item.searchAlias ?? '',
          item.id,
        ],
        header: Text(
          context.l10n.calculator_nationality,
          style: CalculatorStyles.text(
            context,
            AppTypography.accountDetailsTitle,
          ),
        ),
        itemBuilder: (context, nationality) => ListTile(
          key: ValueKey('nationality-${nationality.id}'),
          title: Text(
            nationality.label(Directionality.of(context) == TextDirection.rtl),
          ),
          selected: nationality.id == data.draft.nationalityId,
          trailing: nationality.id == data.draft.nationalityId
              ? CalculatorStyles.icon(
                  context,
                  Assets.icons.svg.calculator.selected,
                  size: 15,
                )
              : null,
          onTap: () => Navigator.of(context).pop(nationality.id),
        ),
      ),
    );
    if (context.mounted && enabled && id != null) onNationality(id);
  }

  @override
  Widget build(BuildContext context) {
    final value =
        data.nationality?.label(
          Directionality.of(context) == TextDirection.rtl,
        ) ??
        context.l10n.community_choose;
    final canChoose = enabled && data.options.nationalities.isNotEmpty;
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
        Semantics(
          key: const ValueKey('calculator-nationality-semantics'),
          excludeSemantics: true,
          button: true,
          enabled: canChoose,
          onTap: canChoose ? () => _choose(context) : null,
          label: context.l10n.calculator_nationality,
          value: value,
          child: Material(
            color: context.colors.accountCardSurface,
            borderRadius: BorderRadius.circular(14.0.r),
            child: InkWell(
              key: const ValueKey('calculator-nationality'),
              onTap: canChoose ? () => _choose(context) : null,
              borderRadius: BorderRadius.circular(14.0.r),
              child: Container(
                constraints: BoxConstraints(minHeight: 56.0.hMax),
                padding: EdgeInsets.symmetric(
                  horizontal: 16.0.wMin,
                  vertical: 8.0.hMax,
                ),
                child: Row(
                  children: [
                    CalculatorStyles.icon(
                      context,
                      Assets.icons.svg.calculator.nationality,
                      color: CalculatorStyles.muted(context),
                    ),
                    SizedBox(width: 12.0.wMin),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n.calculator_nationality,
                            style: CalculatorStyles.text(
                              context,
                              AppTypography.communityChoiceLabel,
                              color: CalculatorStyles.muted(context),
                            ),
                          ),
                          Text(
                            value,
                            style: CalculatorStyles.text(
                              context,
                              AppTypography.calculatorNationality,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12.0.wMin),
                    RotatedBox(
                      quarterTurns: 1,
                      child: CalculatorStyles.icon(
                        context,
                        Assets.icons.svg.calculator.nationalityChevron,
                        color: CalculatorStyles.muted(context),
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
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
