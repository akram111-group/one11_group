import 'package:freezed_annotation/freezed_annotation.dart';

import 'pagination_model.dart';
part 'base_pagination_response.freezed.dart';
part 'base_pagination_response.g.dart';

@Freezed(genericArgumentFactories: true)
abstract class BasePaginationResponse<T> with _$BasePaginationResponse<T> {
  const factory BasePaginationResponse({
    @Default([]) List<T> data,
    required PaginationModel pagination,
  }) = _BasePaginationResponse<T>;
  factory BasePaginationResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Object?) fromJsonT,
  ) => _$BasePaginationResponseFromJson(json, fromJsonT);
}
