import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';

abstract final class CommunityStyles {
  static Color supportingColor(BuildContext context) =>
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
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: _sizes[asset.path]!,
    size: size,
    color: color ?? supportingColor(context),
  );
  static InputDecoration occupation(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.search.r),
      borderSide: BorderSide(color: context.colors.blackAlpha0, width: 1.5),
    );
    return InputDecoration(
      hintText: context.l10n.community_occupation,
      hintStyle: text(
        context,
        AppTypography.input,
        color: supportingColor(context),
      ),
      filled: true,
      fillColor: context.colors.accountCardSurface,
      constraints: BoxConstraints(minHeight: 56.0.hMax),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16.0.wMin,
        vertical: 16.0.hMax,
      ),
      border: border,
      enabledBorder: border,
      disabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: context.colors.gold500, width: 1.5),
      ),
      errorBorder: border.copyWith(
        borderSide: BorderSide(color: context.colors.error, width: 1.5),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: BorderSide(color: context.colors.error, width: 1.5),
      ),
      prefixIconConstraints: BoxConstraints(minWidth: 48.0.wMin),
      prefixIcon: Padding(
        padding: EdgeInsetsDirectional.only(start: 16.0.wMin, end: 12.0.wMin),
        child: icon(context, Assets.icons.svg.community.occupation),
      ),
    );
  }

  static final _sizes = {
    Assets.icons.svg.community.members.path: const Size.square(24.2706),
    Assets.icons.svg.community.close.path: const Size.square(14.9358),
    Assets.icons.svg.community.nationality.path: const Size.square(18.6697),
    Assets.icons.svg.community.community.path: const Size.square(18.6697),
    Assets.icons.svg.community.occupation.path: const Size.square(18.6697),
    Assets.icons.svg.community.nationalityChevron.path: const Size.square(
      14.9358,
    ),
    Assets.icons.svg.community.communityChevron.path: const Size.square(
      14.9358,
    ),
    Assets.icons.svg.community.join.path: const Size.square(16.8027),
  };
}
