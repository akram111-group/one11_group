part of 'application_fees_bloc.dart';

sealed class ApplicationFeesEvent {
  const ApplicationFeesEvent();
}

final class ApplicationFeesFetchRequested extends ApplicationFeesEvent {
  const ApplicationFeesFetchRequested({required this.applicationId});
  final String applicationId;
}
