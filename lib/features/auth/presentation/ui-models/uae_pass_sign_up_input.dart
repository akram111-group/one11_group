import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';

import '../../../../core/utils/forms/validators/custom_must_match_validator.dart';
import '../../domain/entities/dialing_country.dart';
import 'auth_phone_validator.dart';
import 'birth_date_validator.dart';

part 'uae_pass_sign_up_input.freezed.dart';
part 'uae_pass_sign_up_input.gform.dart';

@Freezed(toStringOverride: false)
@ReactiveFormAnnotation()
@FormGroupAnnotation(
  validators: [CustomMustMatchValidator('password', 'confirmPassword')],
)
abstract class UaePassSignUpInput with _$UaePassSignUpInput {
  const factory UaePassSignUpInput({
    @FormControlAnnotation() @Default('') String emiratesId,
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default('')
    String firstName,
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default('')
    String lastName,
    @FormControlAnnotation(
      validators: [RequiredValidator(), BirthDateValidator()],
    )
    DateTime? dateOfBirth,
    @FormControlAnnotation(validators: [RequiredValidator(), EmailValidator()])
    @Default('')
    String email,
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default(DialingCountry.uae)
    DialingCountry country,
    @FormControlAnnotation(
      validators: [RequiredValidator(), AuthPhoneValidator()],
    )
    @Default('')
    String phone,
    @FormControlAnnotation(
      validators: [RequiredValidator(), MinLengthValidator(8)],
    )
    @Default('')
    String password,
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default('')
    String confirmPassword,
  }) = _UaePassSignUpInput;
}
