import 'package:reactive_forms/reactive_forms.dart';

/// Basic syntax only. Country-specific rules will follow the API contract.
class AuthPhoneValidator extends Validator<dynamic> {
  const AuthPhoneValidator({this.minLength = 4, this.maxLength = 15});
  final int minLength;
  final int? maxLength;

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    if (value == null || value.isEmpty) return null;
    return RegExp(r'^[0-9]+$').hasMatch(value) &&
            value.length >= minLength &&
            (maxLength == null || value.length <= maxLength!)
        ? null
        : {ValidationMessage.pattern: true};
  }
}
