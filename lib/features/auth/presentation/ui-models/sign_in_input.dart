import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';

import '../../domain/entities/dialing_country.dart';
import 'auth_phone_validator.dart';

part 'sign_in_input.freezed.dart';
part 'sign_in_input.gform.dart';

@Freezed(toStringOverride: false)
@ReactiveFormAnnotation()
abstract class SignInInput with _$SignInInput {
  const factory SignInInput({
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default(DialingCountry.uae)
    DialingCountry country,
    @FormControlAnnotation(
      validators: [
        RequiredValidator(),
        AuthPhoneValidator(minLength: 1, maxLength: null),
      ],
    )
    @Default('')
    String phone,
    @FormControlAnnotation(validators: [RequiredValidator(), EmailValidator()])
    @Default('')
    String email,
    // Sign-in must accept existing passwords; registration strength rules do
    // not belong on this screen.
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default('')
    String password,
  }) = _SignInInput;
}
