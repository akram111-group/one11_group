import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Preserve existing downloads and share in-progress downloads with visible
/// images. The disk policy concerns inactive files, not HTTP freshness.
class _ImageFiles extends CacheManager with ImageCacheManager {
  _ImageFiles(FileService downloads)
    : super(
        Config(
          DefaultCacheManager.key,
          stalePeriod: const Duration(days: 14),
          maxNrOfCacheObjects: 160,
          fileService: downloads,
        ),
      );
}

class ImageLoading {
  // See benchmark/image_concurrency_test.dart. Limit contention between large
  // photos, but leave room for the smaller Home cards during cover prefetch.
  static const _normalLimit = 2;
  static final _downloads = HttpFileService()..concurrentFetches = _normalLimit;

  static void setBackgroundCoverActive(bool active) {
    // Only affects newly admitted downloads. Existing transfers are shared.
    _downloads.concurrentFetches = active ? 4 : _normalLimit;
  }

  static final _unmetered = ValueNotifier(false);
  static ValueListenable<bool> get unmetered => _unmetered;
  static final _prefetchAllowed = ValueNotifier(false);
  static ValueListenable<bool> get prefetchAllowed => _prefetchAllowed;

  static void _syncPrefetch() {
    _prefetchAllowed.value =
        _unmetered.value &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  static int decodeWidth(double logicalWidth, double density) =>
      (logicalWidth * density).ceil().clamp(1, 2048);

  static bool _started = false;

  static void initialize() {
    if (_started ||
        kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.android)) {
      return;
    }
    _started = true;
    _unmetered.addListener(_syncPrefetch);
    AppLifecycleListener(onStateChange: (_) => _syncPrefetch());
    CachedNetworkImageProvider.defaultCacheManager = _ImageFiles(_downloads);
    const limit = 64 * 1024 * 1024;
    if (imageCache.maximumSizeBytes > limit) {
      imageCache.maximumSizeBytes = limit;
    }
    const EventChannel('one11/image_prefetch').receiveBroadcastStream().listen(
      (available) => _unmetered.value = available == true,
      onError: (Object _) => _unmetered.value = false,
      onDone: () => _unmetered.value = false,
    );
  }

  static Future<void> warm(String url) async {
    await CachedNetworkImageProvider.defaultCacheManager.getSingleFile(
      url,
      key: url,
    );
  }
}
