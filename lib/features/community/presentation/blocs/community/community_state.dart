part of 'community_bloc.dart';

class CommunityEditorData {
  const CommunityEditorData(this.setup, {this.joined = false});
  final CommunitySetup setup;
  final bool joined;
}

sealed class CommunityState {
  const CommunityState([this.data]);

  final CommunityEditorData? data;
  Failure? get failure => null;
}

final class CommunityInitial extends CommunityState {
  const CommunityInitial();
}

final class CommunityLoading extends CommunityState {
  const CommunityLoading([super.data]);
}

final class CommunitySuccessful extends CommunityState {
  const CommunitySuccessful(CommunityEditorData super.data);
}

final class CommunityFailure extends CommunityState {
  const CommunityFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
