import 'configuration.dart';

/// Opt in only repositories whose catalogue requests always skip auth.
abstract interface class PublicCatalogueSource {
  Configuration get configuration;
}

/// Keep only the latest public card metadata per API origin. HydratedBloc also
/// calls toJson after restoration, so do not extend the TTL on reads or taps.
class PublicCatalogueCache<T extends Object> {
  PublicCatalogueCache(Object source)
    : id = source is PublicCatalogueSource ? source.configuration.baseUrl : '';

  final String id;
  T? _last;
  int? _saved;

  bool isYoungerThan(Duration lifetime) {
    final saved = _saved;
    if (saved == null) return false;
    final age = DateTime.now().millisecondsSinceEpoch - saved;
    return age >= 0 && age < lifetime.inMilliseconds;
  }

  T? read(Map<String, dynamic> json, T Function() decode) {
    final saved = json['saved'];
    if (id.isEmpty || saved is! int) return null;
    final age = DateTime.now().millisecondsSinceEpoch - saved;
    if (age < 0 || age >= const Duration(days: 1).inMilliseconds) return null;
    try {
      _last = decode();
      _saved = saved;
      return _last;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  Map<String, dynamic>? write(T data, Map<String, dynamic> Function() encode) {
    if (id.isEmpty || identical(data, _last)) return null;
    final fields = encode();
    _last = data;
    _saved = DateTime.now().millisecondsSinceEpoch;
    return {'saved': _saved, ...fields};
  }

  String? image(Uri? url) {
    if (url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        url.hasFragment) {
      return null;
    }
    if (!url.hasQuery) return url.toString();
    final endpoint = Uri.parse(id).resolve('open-file');
    final paths = url.queryParametersAll['file'];
    if (url.origin != endpoint.origin ||
        url.path != endpoint.path ||
        url.queryParameters.length != 1 ||
        paths == null ||
        paths.length != 1) {
      return null;
    }
    final path = paths.single;
    if ((!path.startsWith('files/') && !path.startsWith('images/')) ||
        path.contains('?') ||
        path.contains('#') ||
        path.split('/').contains('..')) {
      return null;
    }
    return url.toString();
  }

  Uri? readImage(Object? value) {
    if (value == null) return null;
    final uri = Uri.parse(value as String);
    if (image(uri) == null) {
      throw const FormatException('Invalid image reference');
    }
    return uri;
  }
}
