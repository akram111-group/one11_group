import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';
import 'suggestion_mobile_validator.dart';
part 'suggestion_input.freezed.dart';
part 'suggestion_input.gform.dart';

@Freezed(toStringOverride: false)
@ReactiveFormAnnotation()
abstract class SuggestionInput with _$SuggestionInput {
  const factory SuggestionInput({
    @FormControlAnnotation(
      validators: [RequiredValidator(), MaxLengthValidator(255)],
    )
    @Default('')
    String firstName,
    @FormControlAnnotation(validators: [RequiredValidator(), EmailValidator()])
    @Default('')
    String email,
    @FormControlAnnotation(validators: [SuggestionMobileValidator()])
    @Default('')
    String mobile,
    @FormControlAnnotation(validators: [RequiredValidator()])
    @Default('')
    String message,
  }) = _SuggestionInput;
}
