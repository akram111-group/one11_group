import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'image_loading.dart';

/// For a zero-cache-extent viewport. Let visible children start their image
/// requests first, then warm only the next two distinct files on disk.
class ImageFeed extends StatefulWidget {
  const ImageFeed({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    required this.imagesForRow,
    this.prefetchAllowed,
    this.loadImage = ImageLoading.warm,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final Iterable<Uri?> Function(int) imagesForRow;
  final ValueListenable<bool>? prefetchAllowed;
  final Future<void> Function(String) loadImage;

  @override
  State<ImageFeed> createState() => _ImageFeedState();
}

class _ImageFeedState extends State<ImageFeed> with WidgetsBindingObserver {
  ValueListenable<bool> get _network =>
      widget.prefetchAllowed ?? ImageLoading.unmetered;
  int _first = 0, _last = -1;
  bool _reverse = false, _visible = false, _busy = false;
  Timer? _timer;
  List<String> _queue = const [];
  final _warmed = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _network.addListener(_schedule);
  }

  @override
  void didUpdateWidget(ImageFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.prefetchAllowed != widget.prefetchAllowed) {
      (oldWidget.prefetchAllowed ?? ImageLoading.unmetered).removeListener(
        _schedule,
      );
      _network.addListener(_schedule);
    }
    _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible =
        TickerMode.valuesOf(context).enabled &&
        ModalRoute.isCurrentOf(context) != false;
    _schedule();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _schedule();

  void _layout(int first, int last) {
    if (first == _first && last == _last) return;
    _reverse = first < _first || (first == _first && last < _last);
    _first = first;
    _last = last;
    _schedule();
  }

  bool get _allowed =>
      mounted &&
      _visible &&
      _network.value &&
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  void _schedule() {
    _timer?.cancel();
    _queue = const [];
    if (!_allowed || _last < 0 || _last >= widget.itemCount) return;
    _timer = Timer(const Duration(milliseconds: 180), () {
      if (!_allowed) return;
      final urls = <String>{};
      final step = _reverse ? -1 : 1;
      for (
        int i = (_reverse ? _first : _last) + step;
        i >= 0 && i < widget.itemCount && urls.length < 2;
        i += step
      ) {
        for (final uri in widget.imagesForRow(i)) {
          if (uri != null &&
              uri.scheme == 'https' &&
              uri.host.isNotEmpty &&
              uri.userInfo.isEmpty) {
            urls.add(uri.toString());
            if (urls.length == 2) break;
          }
        }
      }
      _warmed.retainAll(urls);
      _queue = urls.toList();
      unawaited(_drain());
    });
  }

  Future<void> _drain() async {
    if (_busy) return;
    _busy = true;
    try {
      while (_allowed && _queue.isNotEmpty) {
        final url = _queue.removeAt(0);
        if (!_warmed.add(url)) continue;
        try {
          await widget.loadImage(url);
        } on Exception {
          // A visible card can retry through its normal image provider.
          _warmed.remove(url);
        }
      }
    } finally {
      _busy = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _network.removeListener(_schedule);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SliverList(
    delegate: _VisibleRows(widget.itemBuilder, widget.itemCount, _layout),
  );
}

class _VisibleRows extends SliverChildBuilderDelegate {
  _VisibleRows(super.builder, int count, this.onLayout)
    : super(childCount: count);

  final void Function(int, int) onLayout;

  @override
  void didFinishLayout(int firstIndex, int lastIndex) =>
      onLayout(firstIndex, lastIndex);
}
