import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'account_styles.dart';

abstract final class PersonalDetailsStyles {
  static Widget icon(
    BuildContext context,
    SvgGenImage asset, {
    double size = 20,
    bool directional = false,
    Color? color,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: _sizes[asset.path]!,
    size: size,
    mirrorInRtl: directional,
    color: color ?? context.colors.accountSupportingText,
  );
  static InputDecoration field(
    BuildContext context, {
    String? hint,
    SvgGenImage? icon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.search.r),
      borderSide: BorderSide(color: context.colors.blackAlpha0, width: 1.5),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: AccountStyles.text(
        context,
        AppTypography.input,
        color: context.colors.accountSupportingText,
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
      errorMaxLines: 3,
      prefixIconConstraints: BoxConstraints(minWidth: 48.0.wMin),
      prefixIcon: icon == null
          ? null
          : Padding(
              padding: EdgeInsetsDirectional.only(
                start: 16.0.wMin,
                end: 12.0.wMin,
              ),
              child: PersonalDetailsStyles.icon(context, icon),
            ),
    );
  }

  static final _sizes = {
    Assets.icons.svg.accountDetails.lock.path: const Size.square(18.6697),
    Assets.icons.svg.accountDetails.eye.path: const Size.square(19.6032),
    Assets.icons.svg.accountDetails.trash.path: const Size.square(18),
    Assets.icons.svg.accountDetails.dismiss.path: const Size.square(14),
    Assets.icons.svg.accountDetails.warning.path: const Size.square(18),

    Assets.icons.svg.accountDetails.back.path: const Size(18.6697, 18.6697),
    Assets.icons.svg.accountDetails.calendar.path: const Size(18.6697, 18.6697),
    Assets.icons.svg.accountDetails.camera.path: const Size(14.0023, 14.0023),
    Assets.icons.svg.accountDetails.chevron.path: const Size(13.0688, 13.0688),
    Assets.icons.svg.accountDetails.email.path: const Size(18.6697, 18.6697),
    Assets.icons.svg.accountDetails.person.path: const Size(18.6697, 18.6697),
    Assets.icons.svg.accountDetails.phone.path: const Size(18.6697, 18.6697),
  };
}
