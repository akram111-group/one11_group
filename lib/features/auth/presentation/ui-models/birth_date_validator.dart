import 'package:reactive_forms/reactive_forms.dart';

class BirthDateValidator extends Validator<dynamic> {
  const BirthDateValidator();
  static const validationKey = 'birthDateInFuture';

  @override
  Map<String, dynamic>? validate(AbstractControl<dynamic> control) {
    final value = control.value;
    if (value is! DateTime) return null;
    final now = DateTime.now();
    final date = DateTime(value.year, value.month, value.day);
    return date.isAfter(DateTime(now.year, now.month, now.day))
        ? {validationKey: true}
        : null;
  }
}
