import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';
part 'property_search_input.freezed.dart';
part 'property_search_input.gform.dart';

@freezed
@ReactiveFormAnnotation()
abstract class PropertySearchInput with _$PropertySearchInput {
  const factory PropertySearchInput({
    @FormControlAnnotation() @Default('') String query,
  }) = _PropertySearchInput;
}
