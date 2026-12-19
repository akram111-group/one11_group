import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';
part 'community_input.freezed.dart';
part 'community_input.gform.dart';

@Freezed(toStringOverride: false)
@ReactiveFormAnnotation()
abstract class CommunityInput with _$CommunityInput {
  const factory CommunityInput({
    @FormControlAnnotation(validators: [RequiredValidator()])
    String? nationalityId,
    @FormControlAnnotation(validators: [RequiredValidator()])
    String? communityId,
    @FormControlAnnotation() @Default('') String occupation,
  }) = _CommunityInput;
}
