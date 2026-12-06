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
