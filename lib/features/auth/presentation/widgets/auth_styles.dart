import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';

abstract final class AuthStyles {
  /// Use the reference project's centralized, responsive typography resolver.
  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);

  static InputDecoration field(
    BuildContext context, {
    String? hint,
    Color? hintColor,
    SvgGenImage? icon,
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
        color: hintColor ?? context.colors.muted,
      ),
      errorStyle: text(
        context,
        AppTypography.caption,
        color: context.colors.error,
      ),
      filled: true,
      fillColor: context.colors.surfaceContainer,
      constraints: BoxConstraints(minHeight: 56.0.hMax),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16.0.wMin,
        vertical: 16.0.hMax,
      ),
      border: border,
      enabledBorder: border,
      disabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: context.colors.primary, width: 1.5),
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
              child: AuthAssetIcon(asset: icon),
            ),
    );
  }
}

class AuthAssetIcon extends StatelessWidget {
  const AuthAssetIcon({
    required this.asset,
    this.size = 20,
    this.color,
    this.mirrorInRtl = false,
    super.key,
  });

  final SvgGenImage asset;
  final double size;
  final Color? color;
  final bool mirrorInRtl;

  // Exported square SVG dimensions. Reserve their natural size even while the
  // asset loads, so FittedBox never computes a transform from a zero-size child.
  static final _sourceSizes = {
    Assets.icons.svg.auth.back.path: 20.5367,
    Assets.icons.svg.auth.chevronDown.path: 13.0688,
    Assets.icons.svg.auth.phone.path: 18.6697,
    Assets.icons.svg.auth.lock.path: 18.6697,
    Assets.icons.svg.auth.eye.path: 19.6032,
    Assets.icons.svg.auth.uaePass.path: 22.4037,
    Assets.icons.svg.auth.recoveryEmail.path: 18.6697,
    Assets.icons.svg.auth.email.path: 20.5367,
    Assets.icons.svg.auth.registrationName.path: 18.6697,
    Assets.icons.svg.auth.registrationChevron.path: 13.0688,
    Assets.icons.svg.auth.registrationPhone.path: 18.6697,
    Assets.icons.svg.auth.registrationEmail.path: 18.6697,
    Assets.icons.svg.auth.registrationLock.path: 18.6697,
    Assets.icons.svg.auth.registrationEye.path: 19.6032,
    Assets.icons.svg.auth.registrationUaePass.path: 22.4037,
    Assets.icons.svg.auth.uaeId.path: 18.6697,
    Assets.icons.svg.auth.uaeName.path: 18.6697,
    Assets.icons.svg.auth.uaeCalendar.path: 18.6697,
    Assets.icons.svg.auth.uaeDateChevron.path: 14.9358,
    Assets.icons.svg.auth.uaeEmail.path: 18.6697,
    Assets.icons.svg.auth.uaeCountryChevron.path: 13.0688,
    Assets.icons.svg.auth.uaePhoneField.path: 18.6697,
    Assets.icons.svg.auth.uaePassword.path: 18.6697,
    Assets.icons.svg.auth.uaePasswordEye.path: 19.6032,
    Assets.icons.svg.auth.uaeConfirmPassword.path: 18.6697,
    Assets.icons.svg.auth.uaeConfirmEye.path: 19.6032,
    Assets.icons.svg.auth.uaeMobileSignIn.path: 20.5367,
  };

  @override
  Widget build(BuildContext context) => BaseSvgIcon(
    asset: asset,
    sourceSize: Size.square(_sourceSizes[asset.path]!),
    size: size,
    color: color,
    mirrorInRtl: mirrorInRtl,
  );
}
