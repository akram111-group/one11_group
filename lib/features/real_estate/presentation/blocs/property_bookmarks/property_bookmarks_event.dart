part of 'property_bookmarks_bloc.dart';

sealed class PropertyBookmarksEvent {}

final class PropertyBookmarksRequested extends PropertyBookmarksEvent {}

final class PropertyBookmarksToggleRequested extends PropertyBookmarksEvent {
  PropertyBookmarksToggleRequested(this.id);
  final String id;
}
