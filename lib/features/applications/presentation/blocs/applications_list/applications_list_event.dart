part of 'applications_list_bloc.dart';

sealed class ApplicationsListEvent {
  const ApplicationsListEvent();
}

final class ApplicationsListFetchRequested extends ApplicationsListEvent {
  const ApplicationsListFetchRequested();
}
