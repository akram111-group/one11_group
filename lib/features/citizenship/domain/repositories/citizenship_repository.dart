import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/citizenship_programme.dart';

abstract class CitizenshipRepository {
  Future<Either<Failure, CitizenshipOverview>> getOverview();
  Future<Either<Failure, List<CitizenshipCountry>>> getCountries();
  Future<Either<Failure, CitizenshipCountryDetail>> getCountry(String id);
}
