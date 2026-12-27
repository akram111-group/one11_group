part of 'service_detail_bloc.dart';

sealed class ServiceDetailEvent {}

final class ServiceDetailRequested extends ServiceDetailEvent {
  ServiceDetailRequested(this.slug);
  final String slug;
}
