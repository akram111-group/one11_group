part of 'community_browse_bloc.dart';

sealed class CommunityBrowseEvent {}

final class CommunityBrowseRequested extends CommunityBrowseEvent {}

final class CommunityBrowseReset extends CommunityBrowseEvent {}
