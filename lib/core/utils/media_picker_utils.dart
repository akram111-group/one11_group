import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:injectable/injectable.dart';

/// Pickers are opened by an explicit feature action, never during app startup.
@lazySingleton
class MediaPickerUtils {
  MediaPickerUtils(this._images);
  final ImagePicker _images;

  Future<LostDataResponse> recoverLostImages() => _images.retrieveLostData();

  Future<XFile?> pickImage({ImageSource source = ImageSource.gallery}) =>
      _images.pickImage(source: source, imageQuality: 85, maxWidth: 2048);

  /// Keep document photos at the resolution provided by the native picker.
  Future<PlatformFile?> pickDocumentImage(ImageSource source) async {
    final image = await _images.pickImage(
      source: source,
      requestFullMetadata: false,
    );
    return image == null ? null : _PickedImage(image);
  }

  Future<List<PlatformFile>> pickFiles({
    List<String>? extensions,
    bool multiple = false,
  }) async {
    if (!multiple) {
      final file = await FilePicker.pickFile(
        type: extensions == null ? FileType.any : FileType.custom,
        allowedExtensions: extensions,
      );
      return file == null ? [] : [file];
    }
    return FilePicker.pickFiles(
      type: extensions == null ? FileType.any : FileType.custom,
      allowedExtensions: extensions,
    );
  }
}

/// Let the existing multipart uploader stream the native file without copying it.
final class _PickedImage extends PlatformFile {
  _PickedImage(this.xFile);

  @override
  final XFile xFile;
  @override
  String get name => xFile.name;
  @override
  Uri get uri => Uri.file(xFile.path);
  @override
  int? lengthSync() => null;
  @override
  Future<int> length() => xFile.length();
  @override
  Future<Uint8List> readAsBytes() => xFile.readAsBytes();
  @override
  Stream<Uint8List> readAsByteStream() => xFile.openRead();
}
