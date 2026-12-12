import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';

import '../../domain/entities/dialing_country.dart';
import 'auth_phone_validator.dart';

part 'create_account_input.freezed.dart';
part 'create_account_input.gform.dart';

@Freezed(toStringOverride: false)
@ReactiveFormAnnotation()
abstract class CreateAccountInput with _$CreateAccountInput {
  const factory CreateAccountInput({
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default('')
    String fullName,
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default(DialingCountry.uae)
    DialingCountry country,
    @FormControlAnnotation(
      validators: [RequiredValidator(), AuthPhoneValidator()],
    )
    @Default('')
    String phone,
    @FormControlAnnotation(validators: [RequiredValidator(), EmailValidator()])
    @Default('')
    String email,
    @FormControlAnnotation(
      validators: [RequiredValidator(), MinLengthValidator(8)],
    )
    @Default('')
    String password,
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
