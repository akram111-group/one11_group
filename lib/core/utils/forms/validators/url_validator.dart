import 'package:reactive_forms/reactive_forms.dart';

class UrlValidator extends Validator<String> {
  const UrlValidator();
  static const validationKey = 'url';
  @override
  Map<String, dynamic>? validate(AbstractControl<String> control) {
    final value = control.value?.trim();
    if (value == null || value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    return uri != null &&
            uri.host.isNotEmpty &&
            (uri.scheme == 'https' || uri.scheme == 'http')
        ? null
        : {validationKey: true};
  }
}
