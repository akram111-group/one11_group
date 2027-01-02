// ignore_for_file: invalid_annotation_target
import 'package:freezed_annotation/freezed_annotation.dart';

part 'sign_in_request_model.freezed.dart';
part 'sign_in_request_model.g.dart';

@Freezed(toStringOverride: false)
abstract class SignInRequestModel with _$SignInRequestModel {
  @JsonSerializable(fieldRename: FieldRename.none)
  const factory SignInRequestModel({
    required String username,
    required String password,
    String? areaCode,
  }) = _SignInRequestModel;
  factory SignInRequestModel.fromJson(Map<String, dynamic> json) =>
      _$SignInRequestModelFromJson(json);
}

@Freezed(toStringOverride: false)
abstract class VerificationRequestModel with _$VerificationRequestModel {
  @JsonSerializable(fieldRename: FieldRename.none)
  const factory VerificationRequestModel({
    required String username,
    String? areaCode,
    String? otp,
  }) = _VerificationRequestModel;
  factory VerificationRequestModel.fromJson(Map<String, dynamic> json) =>
      _$VerificationRequestModelFromJson(json);
}
