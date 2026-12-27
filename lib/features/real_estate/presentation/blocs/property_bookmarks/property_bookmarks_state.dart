part of 'property_bookmarks_bloc.dart';

sealed class PropertyBookmarksState {
  const PropertyBookmarksState([this.data]);

  final Set<String>? data;
  Failure? get failure => null;
}

final class PropertyBookmarksInitial extends PropertyBookmarksState {
  const PropertyBookmarksInitial();
}

final class PropertyBookmarksLoading extends PropertyBookmarksState {
  const PropertyBookmarksLoading([super.data]);
}

final class PropertyBookmarksSuccessful extends PropertyBookmarksState {
  const PropertyBookmarksSuccessful(Set<String> super.data);
}

final class PropertyBookmarksFailure extends PropertyBookmarksState {
  const PropertyBookmarksFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}
