part of 'home_bloc.dart';

sealed class HomeEvent {}

final class HomeRequested extends HomeEvent {
  HomeRequested({this.fresh = false});
  final bool fresh;
}

final class HomeReset extends HomeEvent {}
