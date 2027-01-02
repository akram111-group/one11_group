part of 'service_detail_bloc.dart';

sealed class ServiceDetailState {
  const ServiceDetailState([this.data]);

  final ServiceDetail? data;
  Failure? get failure => null;
}

final class ServiceDetailInitial extends ServiceDetailState {
  const ServiceDetailInitial();
}

final class ServiceDetailLoading extends ServiceDetailState {
  const ServiceDetailLoading([super.data]);
}

final class ServiceDetailSuccessful extends ServiceDetailState {
  const ServiceDetailSuccessful(ServiceDetail super.data);
}

final class ServiceDetailFailure extends ServiceDetailState {
  const ServiceDetailFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
