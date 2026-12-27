import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/presentation/widgets/image_loading.dart';
import '../../../core/presentation/blocs/auth/auth_bloc.dart';
import 'blocs/home/home_bloc.dart';

/// Owns the first Home request only until the route takes its bloc. Never
/// delay navigation for the network, or reuse work from a different session.
class QuickAccessStartup {
  QuickAccessStartup(
    this.auth,
    this.createBloc, {
    this.prefetchAllowed,
    this.loadImage = ImageLoading.warm,
  }) {
    prefetchAllowed?.addListener(_resume);
    _session = auth.stream.listen(_prepare);
    _prepare(auth.state);
  }

  final AuthBloc auth;
  final HomeBloc Function() createBloc;
  final ValueListenable<bool>? prefetchAllowed;
  final _scheduled = <String>{};
  final Future<void> Function(String) loadImage;
  late final StreamSubscription<AuthStatus> _session;
  StreamSubscription<HomeState>? _results;
  HomeBloc? _pending;
  int? _revision;

  void _prepare(AuthStatus status) {
    if (status == AuthStatus.unknown || _revision == auth.revision) return;
    _discard();
    _revision = auth.revision;
    final bloc = _pending = createBloc();
    _resume();
    _results = bloc.stream.listen((_) => _resume());
    bloc.add(HomeRequested());
  }

  void _resume() {
    if (prefetchAllowed?.value == false || auth.revision != _revision) return;
    final data = _pending?.state.data;
    if (data == null) return;
    for (final service in data.services.take(4)) {
      final image = service.image;
      if (image == null || image.scheme != 'https') continue;
      final url = image.toString();
      if (_scheduled.add(url)) unawaited(_tryLoad(url));
    }
  }

  Future<void> _tryLoad(String url) async {
    try {
      await loadImage(url);
    } on Exception {
      // The normal image widget retries on display and owns its fallback.
    }
  }

  HomeBloc take() {
    prefetchAllowed?.removeListener(_resume);
    unawaited(_session.cancel());
    final current = _pending;
    if (current == null || _revision != auth.revision) {
      _discard();
      return createBloc();
    }
    _pending = null;
    unawaited(_results?.cancel());
    return current;
  }

  void _discard() {
    _scheduled.clear();
    unawaited(_results?.cancel());
    unawaited(_pending?.close());
    _pending = null;
  }

  void dispose() {
    prefetchAllowed?.removeListener(_resume);
    unawaited(_session.cancel());
    _discard();
  }
}
