import 'package:reactive_forms/reactive_forms.dart';

/// RegisterRequest requires 8–100 characters and ASCII lower/upper/digit.
class RegistrationPasswordValidator extends Validator<dynamic> {
  const RegistrationPasswordValidator();
  static const validationKey = 'registrationPassword';

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    if (value is! String || value.isEmpty) return null;
    return value.length >= 8 &&
            value.length <= 100 &&
            RegExp('[a-z]').hasMatch(value) &&
            RegExp('[A-Z]').hasMatch(value) &&
            RegExp('[0-9]').hasMatch(value)
        ? null
        : {validationKey: true};
  }
}
