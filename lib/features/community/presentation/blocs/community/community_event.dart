part of 'community_bloc.dart';

sealed class CommunityEvent {}

final class CommunityRequested extends CommunityEvent {}

final class CommunityNationalitySelected extends CommunityEvent {
  CommunityNationalitySelected(this.nationality, {required this.occupation});
  final String nationality;
  final String occupation;
}

final class CommunityJoinRequested extends CommunityEvent {
  CommunityJoinRequested(this.input, {this.photo});
  final CommunityMembershipInput input;
  final ProfilePhotoUpload? photo;
}
