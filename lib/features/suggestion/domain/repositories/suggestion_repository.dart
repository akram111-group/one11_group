import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/suggestion.dart';

abstract interface class SuggestionRepository {
  Future<Either<Failure, Unit>> send(Suggestion suggestion);
}
