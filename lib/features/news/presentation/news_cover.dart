import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';

import '../../../core/presentation/widgets/image_loading.dart';
import '../../../core/theme/dimensions.dart';

/// Use the same safe-area width, insets and decoded cache key as the feed.
abstract final class NewsCover {
  static const maxWidth = 480.0;
  static double inset(double screenWidth) =>
      20 * math.min(1.0, screenWidth / AppDimens.designWidth);

  static ResizeImage provider(String url, MediaQueryData media) {
    final width = math.min(
      maxWidth,
      media.size.width - media.padding.horizontal,
    );
    final cardWidth = width - 2 * inset(media.size.width);
    return ResizeImage(
      CachedNetworkImageProvider(url, cacheKey: url),
      width: ImageLoading.decodeWidth(cardWidth, media.devicePixelRatio),
    );
  }

  static Future<void> preload(BuildContext context, String url) async {
    if (!context.mounted) return;
    final image = provider(url, MediaQuery.of(context));
    // The image provider handles both the original file and the resized frame.
    // precacheImage releases its listener after the frame. Keep no pinned copy.
    var failed = false;
    await precacheImage(image, context, onError: (_, _) => failed = true);
    if (failed) throw Exception('News cover unavailable');
  }
}
