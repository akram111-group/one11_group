class SaveBoxFile {
  const SaveBoxFile({
    required this.id,
    required this.path,
    this.size,
    this.createdAt,
    this.owner,
  });
  static const limit = 25 * 1024 * 1024;
  final int id;
  final String path;
  final int? size, owner;
  final DateTime? createdAt;

  String get name => path
      .split('/')
      .last
      .replaceFirst(RegExp(r'_\d{4}-\d\d-\d\d_\d\d-\d\d-\d\d(?=\.[^.]+$)'), '');
  String get type =>
      name.contains('.') ? name.split('.').last.toUpperCase() : '';

  bool get downloadable {
    final parts = path.split('/');
    if (parts.length != 3 ||
        parts.first != 'user-files' ||
        !RegExp(r'^[1-9]\d*$').hasMatch(parts[1]) ||
        owner != null && parts[1] != owner.toString()) {
      return false;
    }
    return name.trim().isNotEmpty &&
        !name.startsWith('.') &&
        name.length <= 220 &&
        !path.contains(RegExp(r'[\\:%?#"\x00-\x1f\u202a-\u202e\u2066-\u2069]'));
  }

  factory SaveBoxFile.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! int ||
        (value['id'] as int) <= 0 ||
        value['file'] is! String ||
        (value['file'] as String).trim().isEmpty ||
        value['user_id'] != null && value['user_id'] is! int) {
      throw const FormatException('Invalid Save Box file');
    }
    final bytes = int.tryParse(
      (value['size_bytes'] ?? value['size']).toString(),
    );
    return SaveBoxFile(
      id: value['id'] as int,
      path: value['file'] as String,
      owner: value['user_id'] as int?,
      size: bytes != null && bytes > 0 ? bytes : null,
      createdAt: DateTime.tryParse(value['created_at'].toString())?.toLocal(),
    );
  }
}
