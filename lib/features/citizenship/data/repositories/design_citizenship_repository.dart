import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/citizenship_programme.dart';
import '../../domain/repositories/citizenship_repository.dart';
import '../datasources/local/citizenship_design_content.dart';

/// Public Figma reference content, replaceable when programme APIs are supplied.
@LazySingleton(as: CitizenshipRepository)
class DesignCitizenshipRepository implements CitizenshipRepository {
  DesignCitizenshipRepository(this._content);
  final CitizenshipDesignContent _content;
  @override
  Future<Either<Failure, CitizenshipOverview>> getOverview() async =>
      Right(_content.overview);
  @override
  Future<Either<Failure, List<CitizenshipCountry>>> getCountries() async =>
      Right(_content.countries);
  @override
  Future<Either<Failure, CitizenshipCountryDetail>> getCountry(
    String id,
  ) async {
    for (final country in _content.countries) {
      if (country.id == id) {
        return Right(
          CitizenshipCountryDetail(
            country: country,
            information: id == 'antigua-barbuda' ? _content.antigua : null,
          ),
        );
      }
    }
    return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
  }
}
