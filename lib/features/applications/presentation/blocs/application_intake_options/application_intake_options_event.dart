part of 'application_intake_options_bloc.dart';

sealed class ApplicationIntakeOptionsEvent {
  const ApplicationIntakeOptionsEvent();
}

final class ApplicationIntakeOptionsFetchRequested
    extends ApplicationIntakeOptionsEvent {
  const ApplicationIntakeOptionsFetchRequested({required this.service});
  final PublicService service;
}
