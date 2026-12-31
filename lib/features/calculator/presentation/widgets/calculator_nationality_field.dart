import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/dropdowns/searchable_option_list.dart';
import '../../domain/entities/calculator_applicant.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'calculator_styles.dart';

class CalculatorNationalityField extends StatelessWidget {
  const CalculatorNationalityField({
    required this.nationalities,
    required this.selected,
    required this.onSelected,
    required this.fieldId,
    this.enabled = true,
    super.key,
  });

  final List<CalculatorNationality> nationalities;
  final CalculatorNationality? selected;
  final ValueChanged<CalculatorNationality> onSelected;
  final String fieldId;
  final bool enabled;

  Future<void> _choose(BuildContext context) async {
    final choice = await BaseSheet.show<CalculatorNationality>(
      context,
      useRootNavigator: true,
      scrollable: false,
      builder: (context) => SearchableOptionList<CalculatorNationality>(
        items: nationalities,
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
          selected: nationality.id == selected?.id,
          trailing: nationality.id == selected?.id
              ? CalculatorStyles.icon(
                  context,
                  Assets.icons.svg.calculator.selected,
                  size: 15,
                )
              : null,
          onTap: () => Navigator.of(context).pop(nationality),
        ),
      ),
    );
    if (context.mounted && enabled && choice != null) onSelected(choice);
  }

  @override
  Widget build(BuildContext context) {
    final value =
        selected?.label(Directionality.of(context) == TextDirection.rtl) ??
        context.l10n.community_choose;
    final canChoose = enabled && nationalities.isNotEmpty;
    return Semantics(
      key: ValueKey('$fieldId-semantics'),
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
          key: ValueKey(fieldId),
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
    );
  }
}
