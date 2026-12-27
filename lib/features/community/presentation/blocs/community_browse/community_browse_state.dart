part of 'community_browse_bloc.dart';

sealed class CommunityBrowseState {
  const CommunityBrowseState([this.data]);

  final CommunityOverview? data;
  Failure? get failure => null;
}

final class CommunityBrowseInitial extends CommunityBrowseState {
  const CommunityBrowseInitial();
}

final class CommunityBrowseLoading extends CommunityBrowseState {
  const CommunityBrowseLoading([super.data]);
}

final class CommunityBrowseSuccessful extends CommunityBrowseState {
  const CommunityBrowseSuccessful(CommunityOverview super.data);
}

final class CommunityBrowseFailure extends CommunityBrowseState {
  const CommunityBrowseFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
