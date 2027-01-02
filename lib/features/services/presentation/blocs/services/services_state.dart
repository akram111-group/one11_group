part of 'services_bloc.dart';

sealed class ServicesState {
  const ServicesState([this.data]);

  final ServiceCatalogue? data;
  Failure? get failure => null;
}

final class ServicesInitial extends ServicesState {
  const ServicesInitial();
}

final class ServicesLoading extends ServicesState {
  const ServicesLoading([super.data]);
}

final class ServicesSuccessful extends ServicesState {
  const ServicesSuccessful(ServiceCatalogue super.data);
}

final class ServicesFailure extends ServicesState {
  const ServicesFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
