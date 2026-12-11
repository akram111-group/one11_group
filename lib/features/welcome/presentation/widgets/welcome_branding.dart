import 'package:flutter/material.dart';

import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';

class WelcomeBranding extends StatelessWidget {
  const WelcomeBranding({required this.scale, super.key});

  final double scale;

  @override
  Widget build(BuildContext context) {
    final hero = AppTypography.hero;
    final body = AppTypography.welcomeBody;
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.dimens.pageInset * scale,
        13.284 * scale,
        context.dimens.pageInset * scale,
        context.dimens.spacing32 * scale,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Assets.images.welcome.logo.image(
            width: 110 * scale,
            height: 36 * scale,
            fit: BoxFit.contain,
            semanticLabel: context.l10n.app_name,
          ),
          SizedBox(height: context.dimens.spacing20 * scale),
          Text(
            context.l10n.welcome_headline,
            style: context.displayLarge?.copyWith(
              fontSize: hero.fontSize! * scale,
              letterSpacing: context.locale.languageCode == 'ar'
                  ? 0
                  : hero.letterSpacing! * scale,
              color: context.colors.ink900,
            ),
          ),
          SizedBox(height: context.dimens.spacing12 * scale),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 311 * scale),
            child: Text(
              context.l10n.welcome_description,
              style: context.bodyLarge?.copyWith(
                fontSize: body.fontSize! * scale,
                height: body.height,
                letterSpacing: context.locale.languageCode == 'ar'
                    ? 0
                    : body.letterSpacing! * scale,
                color: context.colors.ink900Alpha70,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
