import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'custom_spin_kit_pulse.dart';
import 'image_loading.dart';
import 'thumbnail_image.dart';

/// Keep the original URL (including the file query) as the disk key, even
/// when the server redirects to a temporary storage URL.
class BaseNetworkImage extends StatelessWidget {
  const BaseNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.thumbnail = false,
    this.fit = BoxFit.cover,
    this.filterQuality = FilterQuality.medium,
    this.semanticLabel,
    this.errorBuilder,
  });

  final String url;
  final double? width;
  final double? height;
  final bool thumbnail;
  final BoxFit fit;
  final FilterQuality filterQuality;
  final String? semanticLabel;
  final WidgetBuilder? errorBuilder;

  Widget _fallback(BuildContext context) =>
      errorBuilder?.call(context) ??
      Icon(
        Icons.broken_image_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  @override
  Widget build(BuildContext context) {
    final image = url.trim().isEmpty
        ? _fallback(context)
        : LayoutBuilder(builder: _sizedImage);
    return Semantics(
      image: semanticLabel != null,
      label: semanticLabel,
      excludeSemantics: true,
      child: SizedBox(width: width, height: height, child: image),
    );
  }

  Widget _sizedImage(BuildContext context, BoxConstraints bounds) {
    if (!bounds.hasBoundedWidth || bounds.maxWidth <= 0) {
      return _image(cacheWidth: 2048);
    }
    if (!thumbnail ||
        !bounds.hasBoundedHeight ||
        bounds.maxHeight <= 0 ||
        (fit == BoxFit.cover && bounds.maxWidth > bounds.maxHeight)) {
      return _image(
        cacheWidth: ImageLoading.decodeWidth(
          bounds.maxWidth,
          MediaQuery.devicePixelRatioOf(context),
        ),
      );
    }

    // Keep one original on disk across screens. Resize only the decoded
    // frame, preserving the source aspect ratio for non-square illustrations.
    return Image(
      image: thumbnailImage(
        context,
        CachedNetworkImageProvider(url, cacheKey: url),
        width: bounds.maxWidth,
        height: bounds.maxHeight,
        fit: fit,
      ),
      fit: fit,
      filterQuality: filterQuality,
      frameBuilder: CustomSpinKitPulse.imageFrame,
      errorBuilder: (context, _, _) => _fallback(context),
    );
  }

  Widget _image({int? cacheWidth}) => CachedNetworkImage(
    imageUrl: url,
    cacheKey: url,
    fadeInDuration: Duration.zero,
    fadeOutDuration: Duration.zero,
    memCacheWidth: cacheWidth,
    fit: fit,
    filterQuality: filterQuality,
    placeholder: (_, _) => const CustomSpinKitPulse(),
    errorWidget: (context, _, _) => _fallback(context),
  );
}
