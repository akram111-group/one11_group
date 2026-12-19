import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';

part 'services_search_input.freezed.dart';
part 'services_search_input.gform.dart';

@freezed
@ReactiveFormAnnotation()
abstract class ServicesSearchInput with _$ServicesSearchInput {
  const factory ServicesSearchInput({
    @FormControlAnnotation() @Default('') String query,
  }) = _ServicesSearchInput;
}
