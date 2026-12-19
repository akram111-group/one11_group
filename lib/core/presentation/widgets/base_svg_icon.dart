import 'package:flutter/material.dart';

import '../../utils/assets_generated/assets.gen.dart';
import '../../utils/ext/screen_utils_ext.dart';

/// Preserve exported SVG geometry and reserve finite bounds during loading.
class BaseSvgIcon extends StatelessWidget {
  const BaseSvgIcon({
    required this.asset,
    required this.sourceSize,
    this.size = 20,
    this.color,
    this.mirrorInRtl = false,
    super.key,
  });
  final SvgGenImage asset;
  final Size sourceSize;
  final double size;
  final Color? color;
  final bool mirrorInRtl;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size.wMin,
    child: FittedBox(
      child: SizedBox.fromSize(
        size: sourceSize,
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
