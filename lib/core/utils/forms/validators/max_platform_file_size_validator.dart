import 'package:file_picker/file_picker.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../files/file_utils.dart';

class MaxPlatformFileSizeValidator extends Validator<PlatformFile> {
  const MaxPlatformFileSizeValidator({
    this.maxSizeInBytes = FileUtils.maxUploadSizeInBytes,
  });
  final int maxSizeInBytes;
  static const validationKey = 'maxFileSize';
  @override
  Map<String, dynamic>? validate(AbstractControl<PlatformFile> control) =>
      control.value != null &&
          (control.value!.lengthSync() ?? 0) > maxSizeInBytes
      ? {
          validationKey: {
            'maxSize': maxSizeInBytes,
            'actualSize': (control.value!.lengthSync() ?? 0),
          },
        }
      : null;
}
