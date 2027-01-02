import 'package:flutter/widgets.dart';

/// Decode to the physical size of a thumbnail without changing its aspect
/// ratio. Allow room for cropping when a landscape photo fills a square.
ResizeImage thumbnailImage(
  BuildContext context,
  ImageProvider source, {
  required double width,
  required double height,
  BoxFit fit = BoxFit.contain,
}) {
  final scale =
      MediaQuery.devicePixelRatioOf(context) * (fit == BoxFit.cover ? 2 : 1);
  int pixels(double logical) => (logical * scale).ceil().clamp(1, 2048);
  return ResizeImage(
    source,
    width: pixels(width),
    height: pixels(height),
    policy: ResizeImagePolicy.fit,
  );
}
