import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';
import 'auth_phone_validator.dart';

part 'verification_input.freezed.dart';
part 'verification_input.gform.dart';

@Freezed(toStringOverride: false)
@ReactiveFormAnnotation()
abstract class VerificationInput with _$VerificationInput {
  const factory VerificationInput({
    @FormControlAnnotation(
      validators: [
        RequiredValidator(),
        AuthPhoneValidator(minLength: 6, maxLength: 6),
      ],
    )
    @Default('')
    String code,
  }) = _VerificationInput;
}
