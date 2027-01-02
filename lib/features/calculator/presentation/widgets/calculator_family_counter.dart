import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/calculator_household.dart';
import 'calculator_styles.dart';

class CalculatorFamilyCounter extends StatelessWidget {
  const CalculatorFamilyCounter({
    required this.member,
    required this.count,
    required this.maximum,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });
  final CalculatorFamilyMember member;
  final int count, maximum;
  final ValueChanged<int> onChanged;
  final bool enabled;
  static String memberLabel(
    BuildContext context,
    CalculatorFamilyMember member,
  ) => switch (member) {
    CalculatorFamilyMember.spouse => context.l10n.calculator_spouse,
    CalculatorFamilyMember.childUnder18 =>
      context.l10n.calculator_children_under18,
    CalculatorFamilyMember.childAdult => context.l10n.calculator_children_adult,
    CalculatorFamilyMember.parent => context.l10n.calculator_parents,
  };
  SvgGenImage asset(bool plus) => switch (member) {
    CalculatorFamilyMember.spouse =>
      plus
          ? Assets.icons.svg.calculator.spousePlus
          : Assets.icons.svg.calculator.spouseMinus,
    CalculatorFamilyMember.childUnder18 =>
      plus
          ? Assets.icons.svg.calculator.childUnder18Plus
          : Assets.icons.svg.calculator.childUnder18Minus,
    CalculatorFamilyMember.childAdult =>
      plus
          ? Assets.icons.svg.calculator.childAdultPlus
          : Assets.icons.svg.calculator.childAdultMinus,
    CalculatorFamilyMember.parent =>
      plus
          ? Assets.icons.svg.calculator.parentPlus
          : Assets.icons.svg.calculator.parentMinus,
  };
  @override
  Widget build(BuildContext context) {
    final title = memberLabel(context, member);
    Widget button(bool plus) {
      final active = enabled && (plus ? count < maximum : count > 0);
      final action = active ? () => onChanged(plus ? 1 : -1) : null;
      return Semantics(
        button: true,
        enabled: active,
        onTap: action,
        label: plus
            ? context.l10n.calculator_family_increase(title)
            : context.l10n.calculator_family_decrease(title),
        child: ExcludeSemantics(
          child: Material(
            color: context.colors.blackAlpha0,
            child: InkResponse(
              key: ValueKey('family-${member.name}-${plus ? 'plus' : 'minus'}'),
              onTap: action,
              containedInkWell: true,
              customBorder: const CircleBorder(),
              child: SizedBox.square(
                dimension: 48,
                child: Center(
                  child: Opacity(
                    opacity: active ? 1 : .3,
                    child: Container(
                      width: 40.0.wMin,
                      height: 40.0.wMin,
                      decoration: BoxDecoration(
                        color: plus
                            ? context.colors.gold500
                            : context.colors.surface,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: CalculatorStyles.icon(
                          context,
                          asset(plus),
                          size: 16.8,
                          color: plus
                              ? context.colors.brown950
                              : context.colors.onSurface,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        button(false),
        SizedBox(width: 2.0.wMin),
        ConstrainedBox(
          constraints: BoxConstraints(minWidth: 28.0.wMin),
          child: Semantics(
            liveRegion: true,
            label: title,
            value: '$count',
            child: ExcludeSemantics(
              child: Text(
                '$count',
                key: ValueKey('family-${member.name}-count'),
                textAlign: TextAlign.center,
                style: CalculatorStyles.text(
                  context,
                  AppTypography.calculatorFamilyCount,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 2.0.wMin),
        button(true),
      ],
    );
    final style = CalculatorStyles.text(
      context,
      AppTypography.calculatorFamilyLabel,
    );
    return Container(
      decoration: BoxDecoration(
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(16.0.r),
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        16.0.wMin,
        6.0.hMax,
        12.0.wMin,
        6.0.hMax,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final scaler = MediaQuery.textScalerOf(context);
          final countWidth = (scaler.scale(20.0.spMin) * 2).clamp(
            28.0.wMin,
            double.infinity,
          );
          final remaining =
              constraints.maxWidth - 96 - 4.0.wMin - countWidth - 8.0.wMin;
          final measure = TextPainter(
            text: TextSpan(text: title, style: style),
            textScaler: scaler,
            textDirection: Directionality.of(context),
            maxLines: 1,
          )..layout(maxWidth: remaining.clamp(0, double.infinity));
          final stack = measure.didExceedMaxLines;
          measure.dispose();
          if (stack) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.only(top: 6.0.hMax),
                  child: Text(title, style: style),
                ),
                SizedBox(height: 4.0.hMax),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: controls,
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: Text(title, style: style)),
              SizedBox(width: 8.0.wMin),
              controls,
            ],
          );
        },
      ),
    );
  }
}
