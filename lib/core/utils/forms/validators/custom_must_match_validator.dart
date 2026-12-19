import 'package:reactive_forms/reactive_forms.dart';

/// Form-group validation, following the reference project's matching-password
/// model. Preserve other errors and let normal touched/submitted rules display it.
class CustomMustMatchValidator extends Validator<dynamic> {
  const CustomMustMatchValidator(this.controlName, this.matchingControlName);
  final String controlName;
  final String matchingControlName;

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    if (control is! FormGroup) return null;
    final original = control.control(controlName);
    final confirmation = control.control(matchingControlName);
    final value = confirmation.value;
    if (value == null || value == '' || original.value == value) {
      if (confirmation.hasError(ValidationMessage.mustMatch)) {
        confirmation.removeError(ValidationMessage.mustMatch);
      }
    } else {
      confirmation.setErrors({
        ...confirmation.errors,
        ValidationMessage.mustMatch: true,
      }, markAsDirty: false);
    }
    return null;
  }
}
