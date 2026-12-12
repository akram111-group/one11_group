import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:reactive_forms_annotations/reactive_forms_annotations.dart';

part 'home_search_input.freezed.dart';
part 'home_search_input.gform.dart';

@freezed
@ReactiveFormAnnotation()
abstract class HomeSearchInput with _$HomeSearchInput {
  const factory HomeSearchInput({
    @FormControlAnnotation() @Default('') String query,
  }) = _HomeSearchInput;
}
