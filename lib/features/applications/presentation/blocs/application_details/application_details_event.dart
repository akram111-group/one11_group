part of 'application_details_bloc.dart';

sealed class ApplicationDetailsEvent {
  const ApplicationDetailsEvent();
}

final class ApplicationDetailsFetchRequested extends ApplicationDetailsEvent {
  const ApplicationDetailsFetchRequested({
    required this.applicationId,
    this.familyRoot,
  });
  final String applicationId;
  final String? familyRoot;
}
