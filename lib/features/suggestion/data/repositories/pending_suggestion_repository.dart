import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/suggestion.dart';
import '../../domain/repositories/suggestion_repository.dart';

/// Bind the supplied API contract here; never report an unsent message as sent.
class PendingSuggestionRepository implements SuggestionRepository {
  @override
  Future<Either<Failure, Unit>> send(Suggestion suggestion) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
}
