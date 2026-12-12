import 'package:reactive_forms/reactive_forms.dart';

/// Basic syntax only. Country-specific rules will follow the API contract.
class AuthPhoneValidator extends Validator<dynamic> {
  const AuthPhoneValidator();

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    if (value == null || value.isEmpty) return null;
    return RegExp(r'^[0-9]{4,15}$').hasMatch(value)
        ? null
        : {ValidationMessage.pattern: true};
  }
}
