import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';

abstract final class SuggestionStyles {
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
  static InputDecoration field(
    BuildContext context,
    String hint, {
    SvgGenImage? icon,
    bool multiline = false,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.search.r),
      borderSide: BorderSide(color: context.colors.blackAlpha0, width: 1.5),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: text(
        context,
        AppTypography.input,
        color: supportingColor(context),
      ),
      filled: true,
      fillColor: context.colors.accountCardSurface,
      constraints: BoxConstraints(minHeight: (multiline ? 75.0 : 56.0).hMax),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16.0.wMin,
        vertical: (multiline ? 12.0 : 16.0).hMax,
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
      errorMaxLines: 3,
      prefixIconConstraints: BoxConstraints(minWidth: 48.0.wMin),
      prefixIcon: icon == null
          ? null
          : Padding(
              padding: EdgeInsetsDirectional.only(
                start: 16.0.wMin,
                end: 12.0.wMin,
              ),
              child: SuggestionStyles.icon(context, icon),
            ),
    );
  }

  static final _sizes = {
    Assets.icons.svg.suggestion.idea.path: const Size.square(41.0734),
    Assets.icons.svg.suggestion.person.path: const Size.square(18.6697),
    Assets.icons.svg.suggestion.email.path: const Size.square(18.6697),
    Assets.icons.svg.suggestion.phone.path: const Size.square(18.6697),
    Assets.icons.svg.suggestion.send.path: const Size.square(16.8027),
    Assets.icons.svg.suggestion.close.path: const Size.square(14.9358),
  };
}
