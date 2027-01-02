import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';

abstract final class VisaStyles {
  static Color resultMuted(BuildContext context) =>
      context.theme.brightness == Brightness.light &&
          !MediaQuery.highContrastOf(context)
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
    double size = 16,
    Color? color,
    bool directional = false,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: _sizes[asset.path]!,
    size: size,
    color: color ?? context.colors.accountSupportingText,
    mirrorInRtl: directional,
  );
  static final _sizes = {
    Assets.icons.svg.visa.passportChevron.path: const Size.square(14.9358),
    Assets.icons.svg.visa.residencyChevron.path: const Size.square(14.9358),
    Assets.icons.svg.visa.destinationChevron.path: const Size.square(14.9358),
    Assets.icons.svg.visa.residency.path: const Size(26.1376, 20.5367),
    Assets.icons.svg.accountDetails.back.path: const Size.square(18.6697),
    Assets.icons.svg.visa.share.path: const Size.square(13.0688),
    Assets.icons.svg.visa.flight.path: const Size.square(12.1353),
    Assets.icons.svg.visa.visaRequirement.path: const Size.square(20.5367),
    Assets.icons.svg.visa.online.path: const Size.square(20.5367),
    Assets.icons.svg.visa.external.path: const Size.square(12.1353),
    Assets.icons.svg.visa.residentExemption.path: const Size.square(20.5367),
    Assets.icons.svg.visa.travelDocument.path: const Size.square(20.5367),
    Assets.icons.svg.visa.arrival.path: const Size.square(20.5367),
    Assets.icons.svg.visa.health.path: const Size.square(20.5367),
    Assets.icons.svg.visa.prevention.path: const Size.square(20.5367),
    Assets.icons.svg.visa.applyHelp.path: const Size.square(20.5367),
    Assets.icons.svg.visa.check.path: const Size.square(18.6697),
  };
}
