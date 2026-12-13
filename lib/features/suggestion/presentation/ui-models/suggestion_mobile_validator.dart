import 'package:reactive_forms/reactive_forms.dart';

class SuggestionMobileValidator extends Validator<dynamic> {
  const SuggestionMobileValidator();
  static const validationKey = 'suggestionMobile';
  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = (control.value as String?)?.trim() ?? '';
    if (value.isEmpty) return null;
    final digits = value.replaceAll(RegExp(r'[^0-9]'), '');
    return RegExp(r'^\+?[0-9 ()-]+$').hasMatch(value) &&
            digits.length >= 7 &&
            digits.length <= 15
        ? null
        : {validationKey: true};
  }
}
