/// The API returns storage paths (for example files/avatar.jpg), which must use
/// its file-view endpoint. Absolute CDN URLs remain untouched.
Uri? profileImageUrl(Object? value, Uri apiBase) {
  if (value is! String || value.trim().isEmpty) return null;
  final candidate = Uri.tryParse(value.trim());
  if (candidate == null || candidate.pathSegments.contains('..')) return null;
  if (candidate.hasScheme || candidate.hasAuthority) {
    final absolute = apiBase.resolveUri(candidate);
    return ['http', 'https'].contains(absolute.scheme) &&
            absolute.host.isNotEmpty &&
            absolute.userInfo.isEmpty
        ? absolute
        : null;
  }
  if (candidate.queryParameters.containsKey('file')) {
    return apiBase.resolveUri(candidate);
  }
  return apiBase
      .resolve('open-file')
      .replace(queryParameters: {'file': value.trim()});
}
