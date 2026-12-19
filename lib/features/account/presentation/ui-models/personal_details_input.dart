import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';
import '../../../auth/domain/entities/dialing_country.dart';
import '../../../auth/presentation/ui-models/birth_date_validator.dart';
import 'profile_phone_validator.dart';

part 'personal_details_input.freezed.dart';
part 'personal_details_input.gform.dart';

@Freezed(toStringOverride: false)
@ReactiveFormAnnotation()
abstract class PersonalDetailsInput with _$PersonalDetailsInput {
  const factory PersonalDetailsInput({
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
      validators: [RequiredValidator(), ProfilePhoneValidator()],
    )
    @Default('')
    String phone,
  }) = _PersonalDetailsInput;
}
