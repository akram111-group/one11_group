import 'package:reactive_forms/reactive_forms.dart';

/// Spaces are presentation formatting; the repository receives digits only.
class ProfilePhoneValidator extends Validator<dynamic> {
  const ProfilePhoneValidator();
  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    if (value == null || value.isEmpty) return null;
    return RegExp(
          r'^[0-9]{4,15}$',
        ).hasMatch(value.replaceAll(RegExp(r'\s+'), ''))
        ? null
        : {ValidationMessage.pattern: true};
  }
}
