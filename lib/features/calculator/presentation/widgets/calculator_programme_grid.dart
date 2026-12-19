import 'package:flutter/material.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/calculator_programme.dart';
import 'calculator_programme_card.dart';

class CalculatorProgrammeGrid extends StatelessWidget {
  const CalculatorProgrammeGrid({
    required this.programmes,
    required this.selectedId,
    required this.onSelected,
    super.key,
  });
  final List<CalculatorProgramme> programmes;
  final String? selectedId;
  final ValueChanged<String>? onSelected;
  Widget card(CalculatorProgramme programme) => CalculatorProgrammeCard(
    programme: programme,
    selected: programme.id == selectedId,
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
