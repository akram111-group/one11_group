/// Only the live repositories can identify a truly anonymous response. Keep
/// fixture data, assigned services, search terms and credentials out of storage.
abstract interface class ServiceListCache<T> {
  String get cacheNamespace;
  bool get guest;
  Map<String, dynamic>? publicSnapshot(T data);
  T readSnapshot(Map<String, dynamic> json);
}

bool anonymousRequest(Map<String, dynamic> headers) => !headers.keys.any(
  (key) => const {'authorization', 'cookie'}.contains(key.toLowerCase()),
);

T? restoreServiceList<T>(
  ServiceListCache<T>? cache,
  Map<String, dynamic> json,
) {
  if (cache == null || !cache.guest) return null;
  final saved = json['saved'];
  if (saved is! int) return null;
  final age = DateTime.now().millisecondsSinceEpoch - saved;
  if (age < 0 || age >= const Duration(days: 1).inMilliseconds) return null;
  try {
    return cache.readSnapshot(json);
  } on FormatException {
    return null;
  } on TypeError {
    return null;
  }
}

/// Persist stable public artwork references only. Never save signed CDN URLs.
String? serviceImageReference(Uri? image, String baseUrl) {
  if (image == null ||
      image.scheme != 'https' ||
      image.userInfo.isNotEmpty ||
      image.hasFragment ||
      image.host.isEmpty) {
    return null;
  }
  if (!image.hasQuery) return image.toString();
  final file = image.queryParameters['file'];
  if (file == null ||
      image.queryParameters.length != 1 ||
      !file.startsWith('images/') ||
      file.contains('?') ||
      file.contains('#') ||
      image.path != Uri.parse(baseUrl).resolve('open-file').path ||
      image.origin != Uri.parse(baseUrl).origin) {
    return null;
  }
  return file;
}
