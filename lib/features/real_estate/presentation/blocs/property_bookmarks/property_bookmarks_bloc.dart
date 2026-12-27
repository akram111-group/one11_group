import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/repositories/real_estate_repository.dart';

part 'property_bookmarks_event.dart';
part 'property_bookmarks_state.dart';

@injectable
class PropertyBookmarksBloc
    extends Bloc<PropertyBookmarksEvent, PropertyBookmarksState> {
  PropertyBookmarksBloc({required this.propertyBookmarksRepository})
    : super(const PropertyBookmarksInitial()) {
    on<PropertyBookmarksRequested>(_onRequested);
    on<PropertyBookmarksToggleRequested>(_onToggleRequested);
  }

  final PropertyBookmarksRepository propertyBookmarksRepository;
  int _requestRevision = 0;

  Future<void> _onRequested(
    PropertyBookmarksRequested event,
    Emitter<PropertyBookmarksState> emit,
  ) async {
    final revision = ++_requestRevision;
    emit(PropertyBookmarksLoading(state.data));
    final result = await propertyBookmarksRepository.getSaved();
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(PropertyBookmarksFailure(failure, state.data)),
      (data) => emit(PropertyBookmarksSuccessful(data)),
    );
  }

  Future<void> _onToggleRequested(
    PropertyBookmarksToggleRequested event,
    Emitter<PropertyBookmarksState> emit,
  ) async {
    final id = event.id;

    if (state is PropertyBookmarksLoading || state.data == null) return;
    final revision = ++_requestRevision;
    emit(PropertyBookmarksLoading(state.data));
    final result = await propertyBookmarksRepository.setSaved(
      id,
      !state.data!.contains(id),
    );
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(PropertyBookmarksFailure(failure, state.data)),
      (data) => emit(PropertyBookmarksSuccessful(data)),
    );
  }
}
