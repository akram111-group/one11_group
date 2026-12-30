import 'package:injectable/injectable.dart';
import '../../../../core/utils/media_picker_utils.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../../domain/entities/support_ticket.dart';

@lazySingleton
class SupportScreenshotPicker {
  SupportScreenshotPicker(this._media);
  final MediaPickerUtils _media;
  Future<SupportScreenshot?> pick() async {
    final file = await _media.pickImage();
    if (file == null) return null;
    if (await file.length() > SupportScreenshot.maxBytes) {
      throw const ProfilePhotoException(ProfilePhotoError.tooLarge);
    }
    final image = SupportScreenshot(
      name: file.name,
      bytes: await file.readAsBytes(),
    );
    if (image.contentType == null) {
      throw const ProfilePhotoException(ProfilePhotoError.format);
    }
    return image;
  }
}
