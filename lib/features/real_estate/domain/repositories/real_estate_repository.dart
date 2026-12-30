import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/property.dart';

abstract class RealEstateRepository {
  Future<Either<Failure, List<PropertyCountry>>> getCountries();
  Future<Either<Failure, PropertyCatalogue>> getProperties(String countryId);
  Future<Either<Failure, PropertyDetail>> getProperty(String propertyId);
}
