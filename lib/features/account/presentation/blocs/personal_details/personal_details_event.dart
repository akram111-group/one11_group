part of 'personal_details_bloc.dart';

sealed class PersonalDetailsEvent {}

final class PersonalDetailsRequested extends PersonalDetailsEvent {}

final class PersonalDetailsSaveRequested extends PersonalDetailsEvent {
  PersonalDetailsSaveRequested(this.details, {this.photo});
  final PersonalDetails details;
  final ProfilePhotoUpload? photo;
}
