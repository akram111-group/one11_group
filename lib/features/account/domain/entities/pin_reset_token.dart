/// Opaque 60-character token from the user's reset email; memory only.
class PinResetToken {
  PinResetToken(this.value) {
    if (!RegExp(r'^[a-zA-Z0-9]{60}$').hasMatch(value)) {
      throw ArgumentError('Invalid PIN reset token');
    }
  }
  final String value;
  static PinResetToken? fromInput(String input, Uri apiBase) {
    final text = input.trim();
    if (RegExp(r'^[a-zA-Z0-9]{60}$').hasMatch(text)) return PinResetToken(text);
    final uri = Uri.tryParse(text);
    if (uri == null || uri.userInfo.isNotEmpty || uri.hasFragment) return null;
    final web =
        uri.scheme == 'https' &&
        uri.hasAuthority &&
        uri.host.isNotEmpty &&
        uri.origin == apiBase.origin &&
        uri.path == '/portal/profile';
    final app =
        uri.scheme == 'one11group' &&
        uri.host == 'pin-reset' &&
        uri.path.isEmpty &&
        !uri.hasPort;
    if (!web && !app) return null;
    final values = uri.queryParametersAll['token'];
    if (values == null ||
        values.length != 1 ||
        !RegExp(r'^[a-zA-Z0-9]{60}$').hasMatch(values.single)) {
      return null;
    }
    return PinResetToken(values.single);
  }

  @override
  String toString() => 'PinResetToken(redacted)';
}
