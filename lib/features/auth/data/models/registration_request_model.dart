// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

part 'registration_request_model.freezed.dart';
part 'registration_request_model.g.dart';

/// Wire names belong to data. Avoid generated password-bearing diagnostics.
@Freezed(toStringOverride: false)
abstract class RegistrationRequestModel with _$RegistrationRequestModel {
  @JsonSerializable(fieldRename: FieldRename.none)
  const factory RegistrationRequestModel({
    required String name,
    required String lastName,
    required String email,
    required String areaCode,
    required String mobile,
    required String dob,
    required String password,
    @JsonKey(name: 'password_confirmation')
    required String passwordConfirmation,
    String? nationality,
  }) = _RegistrationRequestModel;

  factory RegistrationRequestModel.fromJson(Map<String, dynamic> json) =>
      _$RegistrationRequestModelFromJson(json);
}
