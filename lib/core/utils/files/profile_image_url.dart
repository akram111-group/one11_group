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

/// Public catalogues can provide a direct image alongside a storage path.
/// Prefer stable HTTPS URLs. Never construct or persist a storage redirect.
Uri? directImageUrl(Object? value) {
  if (value is! String) return null;
  final uri = Uri.tryParse(value.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment ||
      uri.pathSegments.contains('..')) {
    return null;
  }
  return uri;
}

Uri? serviceCardImage(Map row, Uri base) =>
    directImageUrl(row['mobile_image_url']) ??
    profileImageUrl(row['mobile_image'], base) ??
    directImageUrl(row['image_url']) ??
    profileImageUrl(row['image'], base);
