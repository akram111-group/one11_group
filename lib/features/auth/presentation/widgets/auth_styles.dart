import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_radius.dart';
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
        color: context.colors.muted,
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
    Assets.images.auth.back.path: 20.5367,
    Assets.images.auth.chevronDown.path: 13.0688,
    Assets.images.auth.phone.path: 18.6697,
    Assets.images.auth.lock.path: 18.6697,
    Assets.images.auth.eye.path: 19.6032,
    Assets.images.auth.uaePass.path: 22.4037,
    Assets.images.auth.email.path: 20.5367,
    Assets.images.auth.registrationName.path: 18.6697,
    Assets.images.auth.registrationChevron.path: 13.0688,
    Assets.images.auth.registrationPhone.path: 18.6697,
    Assets.images.auth.registrationEmail.path: 18.6697,
    Assets.images.auth.registrationLock.path: 18.6697,
    Assets.images.auth.registrationEye.path: 19.6032,
    Assets.images.auth.registrationUaePass.path: 22.4037,
    Assets.images.auth.uaeId.path: 18.6697,
    Assets.images.auth.uaeName.path: 18.6697,
    Assets.images.auth.uaeCalendar.path: 18.6697,
    Assets.images.auth.uaeDateChevron.path: 14.9358,
    Assets.images.auth.uaeEmail.path: 18.6697,
    Assets.images.auth.uaeCountryChevron.path: 13.0688,
    Assets.images.auth.uaePhoneField.path: 18.6697,
    Assets.images.auth.uaePassword.path: 18.6697,
    Assets.images.auth.uaePasswordEye.path: 19.6032,
    Assets.images.auth.uaeConfirmPassword.path: 18.6697,
    Assets.images.auth.uaeConfirmEye.path: 19.6032,
    Assets.images.auth.uaeMobileSignIn.path: 20.5367,
  };

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size.wMin,
    child: FittedBox(
      child: SizedBox.square(
        dimension: _sourceSizes[asset.path]!,
        child: asset.svg(
          excludeFromSemantics: true,
          matchTextDirection: mirrorInRtl,
          colorFilter: color == null
              ? null
              : ColorFilter.mode(color!, BlendMode.srcIn),
        ),
      ),
    ),
  );
}
