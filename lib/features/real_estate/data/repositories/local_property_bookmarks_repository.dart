import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/repositories/real_estate_repository.dart';

@LazySingleton(as: PropertyBookmarksRepository)
class LocalPropertyBookmarksRepository implements PropertyBookmarksRepository {
  LocalPropertyBookmarksRepository(this._preferences);
  final SharedPreferences _preferences;
  static const _key = 'real_estate_saved_property_ids';
  @override
  Future<Either<Failure, Set<String>>> getSaved() async {
    try {
      return Right(Set.unmodifiable(_preferences.getStringList(_key) ?? []));
    } on Exception {
      return const Left(CacheFailure());
    }
  }

  @override
  Future<Either<Failure, Set<String>>> setSaved(String id, bool saved) async {
    try {
      final ids = (_preferences.getStringList(_key) ?? []).toSet();
      saved ? ids.add(id) : ids.remove(id);
      if (!await _preferences.setStringList(_key, ids.toList()..sort())) {
        return const Left(CacheFailure());
      }
      return Right(Set.unmodifiable(ids));
    } on Exception {
      return const Left(CacheFailure());
    }
  }
}
