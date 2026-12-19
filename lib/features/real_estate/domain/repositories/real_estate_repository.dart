import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/property.dart';

abstract class RealEstateRepository {
  Future<Either<Failure, List<PropertyCountry>>> getCountries();
  Future<Either<Failure, PropertyCatalogue>> getProperties(String countryId);
  Future<Either<Failure, PropertyDetail>> getProperty(String propertyId);
}

/// Device-local bookmarks, kept separate from catalogue/API data.
abstract class PropertyBookmarksRepository {
  Future<Either<Failure, Set<String>>> getSaved();
  Future<Either<Failure, Set<String>>> setSaved(String id, bool saved);
}
