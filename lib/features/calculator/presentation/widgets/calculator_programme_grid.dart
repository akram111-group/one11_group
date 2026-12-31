import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'calculator_styles.dart';
import '../../domain/entities/calculator_programme.dart';
import 'calculator_programme_card.dart';

class CalculatorProgrammeGrid extends StatelessWidget {
  const CalculatorProgrammeGrid({
    required this.programmes,
    required this.selectedIds,
    required this.onToggleAll,
    required this.onSelected,
    super.key,
  });
  final List<CalculatorProgramme> programmes;
  final Set<String> selectedIds;
  final VoidCallback? onToggleAll;
  final ValueChanged<String>? onSelected;
  Widget card(CalculatorProgramme programme) => CalculatorProgrammeCard(
    programme: programme,
    selected: selectedIds.contains(programme.id),
    onSelected: onSelected == null ? null : () => onSelected!(programme.id),
  );
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final columns =
          bounds.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(14.5) > 20
          ? 1
          : 2;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SelectAll(
            count: selectedIds.length,
            total: programmes.length,
            onToggle: onToggleAll,
          ),
          SizedBox(height: 10.0.hMax),
          for (var start = 0; start < programmes.length; start += columns) ...[
            if (start > 0) SizedBox(height: 12.0.hMax),
            if (columns == 1)
              card(programmes[start])
            else
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: card(programmes[start])),
                    SizedBox(width: 12.0.wMin),
                    Expanded(
                      child: start + 1 < programmes.length
                          ? card(programmes[start + 1])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
          ],
        ],
      );
    },
  );
}

class _SelectAll extends StatelessWidget {
  const _SelectAll({
    required this.count,
    required this.total,
    required this.onToggle,
  });
  final int count, total;
  final VoidCallback? onToggle;

  @override
  Widget build(BuildContext context) {
    final all = count == total;
    final partial = count > 0 && !all;
    final label = context.l10n.calculator_select_all;
    final summary = context.l10n.calculator_selected_count(count, total);
    return Semantics(
      label: label,
      value: summary,
      checked: all,
      mixed: partial,
      enabled: onToggle != null,
      onTap: onToggle,
      excludeSemantics: true,
      child: Material(
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('calculator-select-all'),
          onTap: onToggle,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(2, 2, 14, 2),
            child: Row(
              children: [
                IgnorePointer(
                  child: Checkbox(
                    tristate: true,
                    value: partial ? null : all,
                    onChanged: onToggle == null ? null : (_) => onToggle!(),
                    activeColor: context.colors.gold500,
                    checkColor: context.colors.brown950,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
                Expanded(
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(
                        label,
                        style: CalculatorStyles.text(
                          context,
                          AppTypography.calculatorProgrammeTitle,
                        ),
                      ),
                      Text(
                        summary,
                        style: CalculatorStyles.text(
                          context,
                          AppTypography.calculatorProgrammeDescription,
                          color: context.colors.secondaryText,
                        ),
                      ),
                    ],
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
