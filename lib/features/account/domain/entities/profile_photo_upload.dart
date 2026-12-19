import 'dart:typed_data';

enum ProfilePhotoError { format, tooLarge }

class ProfilePhotoException implements Exception {
  const ProfilePhotoException(this.reason);
  final ProfilePhotoError reason;
}

/// An unsaved photo, held in memory until the profile API accepts the update.
class ProfilePhotoUpload {
  ProfilePhotoUpload({required this.name, required Uint8List bytes})
    : bytes = bytes.asUnmodifiableView() {
    if (bytes.length > maxBytes) {
      throw const ProfilePhotoException(ProfilePhotoError.tooLarge);
    }
    final extension = name.split('.').last.toLowerCase();
    final png =
        bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a;
    final jpeg =
        bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff;
    if (!((extension == 'png' && png) ||
        (['jpg', 'jpeg'].contains(extension) && jpeg))) {
      throw const ProfilePhotoException(ProfilePhotoError.format);
    }
  }
  static const maxBytes = 5 * 1024 * 1024;
  final String name;
  final Uint8List bytes;
}
