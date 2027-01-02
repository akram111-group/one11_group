import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show NumberFormat;
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../domain/entities/calculator_programme.dart';

abstract final class CalculatorStyles {
  static Color muted(BuildContext context) =>
      context.theme.brightness == Brightness.light
      ? context.colors.gray500
      : context.colors.accountSupportingText;

  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);
  static Widget icon(
    BuildContext context,
    SvgGenImage asset, {
    double size = 20,
    Color? color,
    bool directional = false,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: _sizes[asset.path]!,
    size: size,
    color: color ?? context.colors.onSurface,
    mirrorInRtl: directional,
  );
  static String name(BuildContext context, CalculatorProgramme programme) =>
      programme.label(Directionality.of(context) == TextDirection.rtl);
  static String category(BuildContext context, CalculatorProgramme programme) =>
      programme.category == null
      ? context.l10n.calc_options
      : programme.category == CalculatorProgrammeCategory.citizenship
      ? context.l10n.calculator_citizenship
      : context.l10n.calculator_golden_visa;
  static String price(BuildContext context, CalculatorProgramme programme) =>
      programme.minimumInvestment == null
      ? ''
      : context.l10n.calculator_from(
          NumberFormat.simpleCurrency(
            locale: 'en_US',
            name: programme.currency,
            decimalDigits: 0,
          ).format(programme.minimumInvestment),
        );
  static final _sizes = {
    Assets.icons.svg.accountDetails.back.path: const Size.square(18.6697),
    Assets.icons.svg.calculator.nationality.path: const Size.square(18.6697),
    Assets.icons.svg.calculator.nationalityChevron.path: const Size.square(
      14.9358,
    ),
    Assets.icons.svg.calculator.ageMinus.path: const Size.square(20.5367),
    Assets.icons.svg.calculator.agePlus.path: const Size.square(20.5367),
    Assets.icons.svg.calculator.spouseMinus.path: const Size.square(15.6797),
    Assets.icons.svg.calculator.spousePlus.path: const Size.square(15.6797),
    Assets.icons.svg.calculator.childUnder18Minus.path: const Size.square(
      15.6797,
    ),
    Assets.icons.svg.calculator.childUnder18Plus.path: const Size.square(
      15.6797,
    ),
    Assets.icons.svg.calculator.childAdultMinus.path: const Size.square(
      15.6797,
    ),
    Assets.icons.svg.calculator.childAdultPlus.path: const Size.square(15.6797),
    Assets.icons.svg.calculator.parentMinus.path: const Size.square(15.6797),
    Assets.icons.svg.calculator.parentPlus.path: const Size.square(15.6797),
    Assets.icons.svg.calculator.estimateArrow.path: const Size.square(14.9358),
    Assets.icons.svg.calculator.resultBack.path: const Size.square(16.8027),
    Assets.icons.svg.calculator.resultClose.path: const Size.square(14.9358),
    Assets.icons.svg.calculator.resultTotal.path: const Size.square(33.6055),
    Assets.icons.svg.calculator.resultInvestment.path: const Size.square(
      22.4037,
    ),
    Assets.icons.svg.calculator.resultFamily.path: const Size.square(22.4037),
    Assets.icons.svg.calculator.resultFees.path: const Size.square(22.4037),
    Assets.icons.svg.calculator.resultConsultation.path: const Size.square(
      18.6697,
    ),
    Assets.icons.svg.calculator.resultRestart.path: const Size.square(14.0023),
    Assets.icons.svg.calculator.selected.path: const Size.square(14.0023),
    Assets.icons.svg.calculator.continueArrow.path: const Size.square(14.9358),
  };
}
