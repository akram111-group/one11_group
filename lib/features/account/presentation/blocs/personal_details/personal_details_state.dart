part of 'personal_details_bloc.dart';

sealed class PersonalDetailsState {
  const PersonalDetailsState([this.data]);

  final PersonalDetails? data;
  Failure? get failure => null;
}

final class PersonalDetailsInitial extends PersonalDetailsState {
  const PersonalDetailsInitial();
}

final class PersonalDetailsLoading extends PersonalDetailsState {
  const PersonalDetailsLoading([super.data]);
}

final class PersonalDetailsSuccessful extends PersonalDetailsState {
  const PersonalDetailsSuccessful(PersonalDetails super.data);
}

final class PersonalDetailsFailure extends PersonalDetailsState {
  const PersonalDetailsFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
