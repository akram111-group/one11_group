// Run separately with flutter test benchmark/image_concurrency_test.dart.
// Use the production cache queue, with a shared synthetic link and no live HTTP.
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:file/file.dart' show File;
import 'package:file/memory.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';

class _Files implements FileSystem {
  final _fs = MemoryFileSystem();
  @override
  Future<File> createFile(String name) async => _fs.file(name);
}

class _Download implements FileServiceResponse {
  _Download(this.contentLength);
  final bytes = StreamController<List<int>>();
  @override
  final int contentLength;
  late int remaining = contentLength;
  @override
  Stream<List<int>> get content => bytes.stream;
  @override
  String? get eTag => null;
  @override
  String get fileExtension => 'png';
  @override
  int get statusCode => 200;
  @override
  DateTime get validTill => DateTime.now().add(const Duration(hours: 1));
}

class _Link extends FileService {
  _Link(this.mbps, this.delay) {
    timer = Timer.periodic(const Duration(milliseconds: 20), _tick);
  }
  final int mbps, delay;
  final active = <_Download>[];
  late final Timer timer;
  int peak = 0;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    await Future<void>.delayed(Duration(milliseconds: delay));
    final download = _Download(int.parse(Uri.parse(url).pathSegments.last));
    active.add(download);
    peak = math.max(peak, active.length);
    return download;
  }

  void _tick(Timer _) {
    if (active.isEmpty) return;
    final share = (mbps * 1000000 / 8 / 50 / active.length).floor();
    for (final file in active.toList()) {
      final n = math.min(file.remaining, share);
      file.bytes.add(Uint8List(n));
      file.remaining -= n;
      if (file.remaining == 0) {
        active.remove(file);
        unawaited(file.bytes.close());
      }
    }
  }
}

void main() {
  // Measure the first visible image, the first four, and total transfer time.
  // File sizes are synthetic, with a large cover and smaller service cards.
  const batches = {
    'news': [1400000, 1100000, 1250000, 870000, 930000, 1200000],
    'home': [100000, 140000, 175000, 90000, 1400000],
    'cover-first': [1400000, 100000, 140000, 175000, 90000],
  };
  for (final link in [(6, 160), (40, 35)]) {
    for (final limit in [2, 3, 4, 6]) {
      for (final batch in batches.entries) {
        test('${link.$1}Mbps ${batch.key} limit $limit', () async {
          final service = _Link(link.$1, link.$2)..concurrentFetches = limit;
          addTearDown(service.timer.cancel);
          final cache = CacheManager(
            Config(
              'benchmark',
              repo: NonStoringObjectProvider(),
              fileSystem: _Files(),
              fileService: service,
            ),
          );
          addTearDown(cache.dispose);
          final watch = Stopwatch()..start();
          final times = await Future.wait([
            for (final (index, size) in batch.value.indexed)
              cache.getSingleFile('https://example.invalid/$index/$size').then((
                file,
              ) {
                expect(file.lengthSync(), size);
                return watch.elapsedMilliseconds;
              }),
          ]);
          expect(service.peak, lessThanOrEqualTo(limit));
          // If News answered first the cover is speculative and the four
          // visible Home cards start immediately after it.
          final visible = batch.key == 'cover-first'
              ? times.skip(1)
              : times.take(4);
          // ignore: avoid_print
          print(
            'RESULT ${link.$1} ${batch.key} $limit first=${visible.first} visible=${visible.reduce(math.max)} all=${times.reduce(math.max)} ms',
          );
        });
      }
    }
  }
}
