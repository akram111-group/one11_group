import 'package:injectable/injectable.dart';
import '../../../../core/utils/media_picker_utils.dart';
import '../../domain/entities/profile_photo_upload.dart';

@lazySingleton
class ProfilePhotoPicker {
  ProfilePhotoPicker(this._media);
  final MediaPickerUtils _media;
  Future<ProfilePhotoUpload?> pick() async {
    final file = await _media.pickImage();
    if (file == null) return null;
    if (await file.length() > ProfilePhotoUpload.maxBytes) {
      throw const ProfilePhotoException(ProfilePhotoError.tooLarge);
    }
    return ProfilePhotoUpload(name: file.name, bytes: await file.readAsBytes());
  }
}
