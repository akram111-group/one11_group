import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'auth_styles.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({required this.onBack, super.key});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 48.0.hMax,
    child: Stack(
      alignment: Alignment.center,
      children: [
        DecoratedBox(
          // Preserve the original colored logo's legibility in dark mode.
          decoration: BoxDecoration(
            color: context.colors.white,
            borderRadius: BorderRadius.circular(AppRadius.s.r),
          ),
          child: Assets.icons.png.auth.logo.image(
            width: 86.0.wMin,
            height: 28.0.wMin,
            fit: BoxFit.contain,
            semanticLabel: context.l10n.app_name,
          ),
        ),
        PositionedDirectional(
          start: 12.0.w,
          top: 0,
          bottom: 0,
          child: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBack,
            icon: AuthAssetIcon(
              asset: Assets.icons.svg.auth.back,
              size: 22,
              color: context.colors.onSurface,
              mirrorInRtl: true,
            ),
          ),
        ),
      ],
    ),
  );
}
