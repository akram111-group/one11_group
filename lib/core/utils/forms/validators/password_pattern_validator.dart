import 'package:reactive_forms/reactive_forms.dart';

/// Configure per auth API policy; blank values belong to RequiredValidator.
class PasswordPatternValidator extends Validator<String> {
  const PasswordPatternValidator({this.minLength = 8});
  final int minLength;
  static const validationKey = 'passwordPattern';
  @override
  Map<String, dynamic>? validate(AbstractControl<String> control) {
    final value = control.value;
    if (value == null || value.isEmpty) return null;
    return value.length >= minLength &&
            RegExp(r'[A-Za-z]').hasMatch(value) &&
            RegExp(r'[0-9]').hasMatch(value)
        ? null
        : {
            validationKey: {'minLength': minLength},
          };
  }
}
