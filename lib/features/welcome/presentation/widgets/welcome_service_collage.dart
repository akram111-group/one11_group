import 'package:flutter/material.dart';

import '../../../../core/theme/app_radius.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';

/// The three staggered columns preserve the source artwork's crop and order.
/// These are decorative service labels, not service-navigation controls.
class WelcomeServiceCollage extends StatelessWidget {
  const WelcomeServiceCollage({
    required this.scale,
    required this.height,
    super.key,
  });

  final double scale;
  final double height;

  @override
  Widget build(BuildContext context) {
    final photos = Assets.icons.png.welcome;
    final icons = Assets.icons.svg.welcome;
    final verticalScale = height / 462;
    // Vertical gaps must compress with the photos on short landscape screens.
    final gap = context.dimens.spacing12 * verticalScale;
    return SizedBox(
      height: height,
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: 510 * verticalScale,
          child: Transform.translate(
            offset: Offset(0, -48 * verticalScale),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.dimens.spacing16.wMin,
              ),
              // Keep the photographic composition unchanged in RTL; the
              // localized labels and branding retain their own direction.
              child: Row(
                textDirection: TextDirection.ltr,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ServicePhoto(
                          photo: photos.residency,
                          icon: icons.residency,
                          label: context.l10n.welcome_residency,
                          height: 200 * verticalScale,
                          scale: scale,
                        ),
                        SizedBox(height: gap),
                        _ServicePhoto(
                          photo: photos.realEstate,
                          icon: icons.realEstate,
                          label: context.l10n.welcome_real_estate,
                          height: 228 * verticalScale,
                          scale: scale,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: 44 * verticalScale),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ServicePhoto(
                            photo: photos.citizenship,
                            icon: icons.citizenship,
                            label: context.l10n.welcome_citizenship,
                            height: 224 * verticalScale,
                            scale: scale,
                          ),
                          SizedBox(height: gap),
                          _ServicePhoto(
                            photo: photos.advisory,
                            icon: icons.advisory,
                            label: context.l10n.welcome_advisory,
                            height: 208 * verticalScale,
                            scale: scale,
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(top: 12 * verticalScale),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _ServicePhoto(
                            photo: photos.visas,
                            icon: icons.visas,
                            label: context.l10n.welcome_visas,
                            centerBadge: true,
                            height: 196 * verticalScale,
                            scale: scale,
                          ),
                          SizedBox(height: gap),
                          _ServicePhoto(
                            photo: photos.attestation,
                            icon: icons.attestation,
                            label: context.l10n.welcome_attestation,
                            badgeInset: 3.34,
                            height: 224 * verticalScale,
                            scale: scale,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ServicePhoto extends StatelessWidget {
  const _ServicePhoto({
    required this.photo,
    required this.icon,
    required this.label,
    required this.height,
    required this.scale,
    this.centerBadge = false,
    this.badgeInset = 10,
  });

  final AssetGenImage photo;
  final SvgGenImage icon;
  final String label;
  final double height;
  final double scale;
  final bool centerBadge;
  final double badgeInset;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    image: true,
    excludeSemantics: true,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.media * scale),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            photo.image(fit: BoxFit.cover, excludeFromSemantics: true),
            Positioned(
              bottom: 10.75 * scale,
              left: (centerBadge ? 3 : badgeInset) * scale,
              right: 3 * scale,
              child: Align(
                alignment: centerBadge
                    ? Alignment.center
                    : Alignment.centerLeft,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: context.colors.white,
                    shape: const StadiumBorder(),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 10.0.wMin,
                      vertical: 6.0.hMax,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox.square(
                          dimension: 13 * scale,
                          child: FittedBox(child: icon.svg()),
                        ),
                        SizedBox(width: context.dimens.spacing4 * scale),
                        Flexible(
                          child: Text(
                            label,
                            textAlign: TextAlign.center,
                            style: context.textStyles.serviceBadge.copyWith(
                              color: context.colors.ink900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
