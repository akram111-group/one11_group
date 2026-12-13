import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';

abstract final class AccountStyles {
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
    double size = 24,
    bool directional = false,
    Color? color,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: _sizes[asset.path]!,
    size: size,
    mirrorInRtl: directional,
    color: color ?? context.colors.onSurface,
  );

  static final _sizes = {
    Assets.icons.svg.account.biometric.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.community.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.communityArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.contact.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.contactArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.dark.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.email.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.emailArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.language.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.languageArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.notifications.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.notificationsHeader.path: const Size(
      19.6032,
      19.6032,
    ),
    Assets.icons.svg.account.password.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.passwordArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.payments.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.paymentsArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.personal.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.personalArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.pin.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.pinArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.profileArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.signOut.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.signOutArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.suggestion.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.suggestionArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.support.path: const Size(22.4037, 22.4037),
    Assets.icons.svg.account.supportArrow.path: const Size(14.9358, 14.9358),
    Assets.icons.svg.account.verified.path: const Size(12.1353, 12.1353),
  };
}
