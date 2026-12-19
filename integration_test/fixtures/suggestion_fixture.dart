import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/suggestion/domain/entities/suggestion.dart';
import 'package:one11_group/features/suggestion/domain/repositories/suggestion_repository.dart';
import 'package:one11_group/injection.dart';

/// Explicit in-memory test transport; no messages leave the device.
class SuggestionFixture implements SuggestionRepository {
  int sends = 0;
  Suggestion? last;
  Failure? failure;
  @override
  Future<Either<Failure, Unit>> send(Suggestion suggestion) async {
    sends++;
    last = suggestion;
    return failure == null ? const Right(unit) : Left(failure!);
  }

  static Future<SuggestionFixture> install() async {
    await getIt.unregister<SuggestionRepository>();
    final fixture = SuggestionFixture();
    getIt.registerSingleton<SuggestionRepository>(fixture);
    return fixture;
  }
}
