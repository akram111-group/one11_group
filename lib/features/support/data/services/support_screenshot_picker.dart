import 'package:injectable/injectable.dart';
import '../../../account/data/services/profile_photo_picker.dart';
import '../../domain/entities/support_ticket.dart';

/// Reuses the existing validated JPG/PNG gallery picker (up to 5 MB).
@lazySingleton
class SupportScreenshotPicker {
  SupportScreenshotPicker(this._picker);
  final ProfilePhotoPicker _picker;
  Future<SupportScreenshot?> pick() async {
    final image = await _picker.pick();
    return image == null
        ? null
        : SupportScreenshot(name: image.name, bytes: image.bytes);
  }
}
