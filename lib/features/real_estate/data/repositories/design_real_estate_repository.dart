import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/property.dart';
import '../../domain/repositories/real_estate_repository.dart';
import '../datasources/local/real_estate_design_content.dart';

@LazySingleton(as: RealEstateRepository)
class DesignRealEstateRepository implements RealEstateRepository {
  DesignRealEstateRepository(this._content);
  final RealEstateDesignContent _content;
  @override
  Future<Either<Failure, List<PropertyCountry>>> getCountries() async =>
      Right(_content.countries);
  @override
  Future<Either<Failure, PropertyCatalogue>> getProperties(
    String countryId,
  ) async {
    final country = _content.countries
        .where((c) => c.id == countryId)
        .firstOrNull;
    if (country == null) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
    }
    return Right(
      PropertyCatalogue(
        country: country,
        properties: _content.properties
            .where((p) => p.countryId == countryId)
            .toList(),
      ),
    );
  }

  @override
  Future<Either<Failure, PropertyDetail>> getProperty(String propertyId) async {
    final property = _content.properties
        .where((p) => p.id == propertyId)
        .firstOrNull;
    if (property == null) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
    }
    return Right(
      PropertyDetail(
        country: _content.countries.firstWhere(
          (c) => c.id == property.countryId,
        ),
        property: property,
      ),
    );
  }
}
