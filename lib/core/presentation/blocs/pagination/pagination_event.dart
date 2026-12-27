part of 'pagination_bloc.dart';

sealed class PaginationEvent {}

final class PaginationRetryRequested extends PaginationEvent {}

final class PaginationRefreshRequested extends PaginationEvent {}

final class PaginationNextPageRequested extends PaginationEvent {}
