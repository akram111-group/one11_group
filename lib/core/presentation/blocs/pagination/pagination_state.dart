part of 'pagination_bloc.dart';

class PaginationState<T> {
  PaginationState({
    List<T> items = const [],
    this.nextPage = 1,
    this.loading = false,
    this.failure,
  }) : items = List.unmodifiable(items);
  final List<T> items;
  final int? nextPage;
  final bool loading;
  final Failure? failure;
}
