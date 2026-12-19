import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';

class WelcomeBranding extends StatelessWidget {
  const WelcomeBranding({required this.scale, super.key});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.dimens.pageInset.w,
        13.284.hMax,
        context.dimens.pageInset.w,
        context.dimens.spacing32.hMax,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Assets.icons.png.welcome.logo.image(
            width: 110 * scale,
            height: 36 * scale,
            fit: BoxFit.contain,
            semanticLabel: context.l10n.app_name,
          ),
          SizedBox(height: context.dimens.spacing20.hMax),
          Text(
            context.l10n.welcome_headline,
            style: context.displayLarge?.copyWith(color: context.colors.ink900),
          ),
          SizedBox(height: context.dimens.spacing12.hMax),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 311 * scale),
            child: Text(
              context.l10n.welcome_description,
              style: context.textStyles.welcomeBody.copyWith(
                color: context.colors.ink900Alpha70,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
