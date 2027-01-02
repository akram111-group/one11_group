import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';

abstract final class HomeStyles {
  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);

  static Widget icon(
    SvgGenImage asset, {
    double size = 20,
    Color? color,
    bool directional = false,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: _sizes[asset.path]!,
    size: size,
    color: color,
    mirrorInRtl: directional,
  );

  static final _sizes = {
    Assets.icons.svg.home.notifications.path: const Size.square(19.6032),
    Assets.icons.svg.home.chat.path: const Size.square(23.9092),
    Assets.icons.svg.home.theme.path: const Size.square(19.6032),
    Assets.icons.svg.home.safetyBox.path: const Size.square(19.6032),
    Assets.icons.svg.home.language.path: const Size.square(19.6032),
    Assets.icons.svg.home.heroArrow.path: const Size.square(14.0023),
    Assets.icons.svg.home.search.path: const Size(16.9049, 18.6697),
    Assets.icons.svg.home.visa.path: const Size.square(25.9883),
    Assets.icons.svg.home.calculator.path: const Size.square(25.9883),
    Assets.icons.svg.home.calendar.path: const Size.square(25.9883),
    Assets.icons.svg.home.support.path: const Size.square(25.9883),
    Assets.icons.svg.home.news.path: const Size.square(25.9883),
    Assets.icons.svg.home.suggestion.path: const Size.square(13.0688),
    Assets.icons.svg.home.citizenshipArrow.path: const Size.square(12.1353),
    Assets.icons.svg.home.attestationArrow.path: const Size.square(12.1353),
    Assets.icons.svg.home.realEstateArrow.path: const Size.square(12.1353),
    Assets.icons.svg.home.visaArrow.path: const Size.square(12.1353),
    Assets.icons.svg.home.community.path: const Size.square(30),
    Assets.icons.svg.home.dismiss.path: const Size.square(14),
    Assets.icons.svg.home.navHome.path: const Size.square(22.4037),
    Assets.icons.svg.home.navApplications.path: const Size.square(22.4037),
    Assets.icons.svg.home.navAppointments.path: const Size.square(22.4037),
    Assets.icons.svg.home.navAccount.path: const Size.square(22.4037),
    Assets.icons.svg.home.navServices.path: const Size.square(26.1376),
  };
}
