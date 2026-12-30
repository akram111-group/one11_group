part of 'support_contacts_bloc.dart';

sealed class SupportContactsState {
  const SupportContactsState([this.data]);
  final SupportContactConfig? data;
}

final class SupportContactsInitial extends SupportContactsState {
  const SupportContactsInitial();
}

final class SupportContactsLoading extends SupportContactsState {
  const SupportContactsLoading();
}

final class SupportContactsFailure extends SupportContactsState {
  const SupportContactsFailure();
}

final class SupportContactsSuccessful extends SupportContactsState {
  const SupportContactsSuccessful(SupportContactConfig super.data);
}
