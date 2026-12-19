import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/suggestion.dart';
import '../../domain/repositories/suggestion_repository.dart';

@injectable
class SuggestionCubit extends RequestCubit<Unit> {
  SuggestionCubit(this._repository);
  final SuggestionRepository _repository;
  Future<void> send(Suggestion suggestion) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(() => _repository.send(suggestion));
  }
}
