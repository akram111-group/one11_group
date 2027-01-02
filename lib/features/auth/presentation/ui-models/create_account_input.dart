import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';

import '../../domain/entities/dialing_country.dart';
import 'auth_phone_validator.dart';
import '../../../../core/utils/forms/validators/custom_must_match_validator.dart';
import 'birth_date_validator.dart';
import 'registration_password_validator.dart';

part 'create_account_input.freezed.dart';
part 'create_account_input.gform.dart';

@Freezed(toStringOverride: false)
@ReactiveFormAnnotation()
@FormGroupAnnotation(
  validators: [CustomMustMatchValidator('password', 'confirmPassword')],
)
abstract class CreateAccountInput with _$CreateAccountInput {
  const factory CreateAccountInput({
    @FormControlAnnotation(
      validators: [RequiredValidator(), MaxLengthValidator(150)],
    )
    @Default('')
    String firstName,
    @FormControlAnnotation(
      validators: [RequiredValidator(), MaxLengthValidator(150)],
    )
    @Default('')
    String lastName,
    @FormControlAnnotation(
      validators: [RequiredValidator(), BirthDateValidator()],
    )
    DateTime? dateOfBirth,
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
    @FormControlAnnotation(
      validators: [RequiredValidator(), RegistrationPasswordValidator()],
    )
    @Default('')
    String password,
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default('')
    String confirmPassword,
    @FormControlAnnotation(
      validators: [
        EqualsValidator<bool>(
          true,
          validationMessage: ValidationMessage.requiredTrue,
        ),
      ],
    )
    @Default(false)
    bool acceptedTerms,
  }) = _CreateAccountInput;
}
