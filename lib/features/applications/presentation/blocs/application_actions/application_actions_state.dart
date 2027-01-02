part of 'application_actions_bloc.dart';

sealed class ApplicationActionsState {
  const ApplicationActionsState();
}

final class ApplicationActionsInitial extends ApplicationActionsState {
  const ApplicationActionsInitial();
}

final class ApplicationActionsLoading extends ApplicationActionsState {
  const ApplicationActionsLoading();
}

enum ApplicationAction { deletion, file, transfer, delivery, tracking }

final class ApplicationActionsSuccessful extends ApplicationActionsState {
  const ApplicationActionsSuccessful(this.action, {this.status = ''});
  final ApplicationAction action;
  final String status;
}

final class ApplicationActionsFailure extends ApplicationActionsState {
  const ApplicationActionsFailure(this.action);
  final ApplicationAction action;
}
