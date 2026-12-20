class SaveBoxFile {
  const SaveBoxFile({required this.id, required this.path});
  final int id;
  final String path;
  String get name => path.split('/').last;
  factory SaveBoxFile.fromJson(Object? value) {
    if (value is! Map ||
        value['id'] is! int ||
        (value['id'] as int) <= 0 ||
        value['file'] is! String ||
        (value['file'] as String).isEmpty) {
      throw const FormatException('Invalid Save Box file');
    }
    return SaveBoxFile(id: value['id'] as int, path: value['file'] as String);
  }
}
