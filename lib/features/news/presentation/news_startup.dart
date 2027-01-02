import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/presentation/widgets/image_loading.dart';
import 'blocs/news_list/news_list_bloc.dart';

/// Prepare one public cover independently of authenticated Home requests.
/// Opening News transfers the bloc and any pending read to the screen.
class NewsStartup {
  NewsStartup(
    this._create, {
    this.prefetchAllowed,
    this.loadImage = ImageLoading.warm,
    this.onCoverActivity,
  });

  final NewsListBloc Function() _create;
  final ValueListenable<bool>? prefetchAllowed;
  final Future<void> Function(String) loadImage;
  final ValueChanged<bool>? onCoverActivity;
  NewsListBloc? _pending;
  StreamSubscription<NewsListState>? _subscription;
  bool _opened = false;
  bool _watching = false;
  bool _loading = false;

  void prepare() {
    if (_opened || _watching || _pending != null) return;
    _watching = true;
    prefetchAllowed?.addListener(_resume);
    _resume();
  }

  void _resume() {
    if (_opened || _loading || prefetchAllowed?.value == false) return;
    final bloc = _pending ??= _create();
    if (bloc.hasRecentCatalogue) {
      unawaited(_cover(bloc.state));
    } else if (bloc.state.catalogue == null && _subscription == null) {
      // A stale hydrated feed is refreshed by the route, never speculatively.
      _subscription = bloc.stream.listen(_onState);
      bloc.add(const NewsListStarted());
    }
  }

  void _onState(NewsListState state) {
    if (state is NewsListSuccessful) {
      unawaited(_cover(state));
    } else if (state is NewsListFailure || state is NewsListEmpty) {
      unawaited(_subscription?.cancel());
      _subscription = null;
    }
  }

  Future<void> _cover(NewsListState state) async {
    final url = state.catalogue?.articles.firstOrNull?.image;
    if (_opened ||
        _loading ||
        prefetchAllowed?.value == false ||
        url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty) {
      return;
    }
    _loading = true;
    onCoverActivity?.call(true);
    try {
      await loadImage(url.toString());
      _stopWatching();
    } on Exception {
      // A later connection change or a visible card can retry.
    } finally {
      _endPrefetch();
    }
  }

  void _endPrefetch() {
    if (!_loading) return;
    _loading = false;
    onCoverActivity?.call(false);
  }

  void _stopWatching() {
    _endPrefetch();
    if (!_watching) return;
    _watching = false;
    prefetchAllowed?.removeListener(_resume);
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  NewsListBloc take() {
    _opened = true;
    _stopWatching();
    final bloc = _pending ?? _create();
    _pending = null;
    return bloc;
  }

  void dispose() {
    _opened = true;
    _stopWatching();
    unawaited(_pending?.close());
    _pending = null;
  }
}
