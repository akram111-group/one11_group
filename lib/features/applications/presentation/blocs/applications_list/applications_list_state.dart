part of 'applications_list_bloc.dart';

sealed class ApplicationsListState {
  const ApplicationsListState([this.data]);

  final List<ApplicationRecord>? data;
  Failure? get failure => null;
}

final class ApplicationsListInitial extends ApplicationsListState {
  const ApplicationsListInitial();
}

final class ApplicationsListLoading extends ApplicationsListState {
  const ApplicationsListLoading([super.data]);
}

final class ApplicationsListSuccessful extends ApplicationsListState {
  const ApplicationsListSuccessful(List<ApplicationRecord> super.data);
}

final class ApplicationsListFailure extends ApplicationsListState {
  const ApplicationsListFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

final class ApplicationsListEmpty extends ApplicationsListSuccessful {
  const ApplicationsListEmpty() : super(const []);
}
