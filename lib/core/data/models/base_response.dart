// Freezed forwards these constructor annotations to generated fields.
// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';

import '../utils/network/api_error_mapper.dart';

part 'base_response.freezed.dart';
part 'base_response.g.dart';

@Freezed(genericArgumentFactories: true)
abstract class BaseResponse<T> with _$BaseResponse<T> {
  const factory BaseResponse({
    T? data,
    @JsonKey(fromJson: ApiErrorMapper.errorMessage) String? message,
    @JsonKey(name: 'errors', fromJson: ApiErrorMapper.errorMessage)
    String? errorsMessage,
    String? error,
    int? statusCode,
  }) = _BaseResponse<T>;

  factory BaseResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object?) fromJsonT,
  ) => _$BaseResponseFromJson(json, fromJsonT);
}
