import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/service_catalogue.dart';
import '../../domain/repositories/services_repository.dart';
import '../datasources/local/services_design_content.dart';

class DesignServicesRepository implements ServicesRepository {
  DesignServicesRepository(this._content);
  final ServicesDesignContent _content;
  @override
  Future<Either<Failure, ServiceCatalogue>> getCatalogue({
    String query = '',
    ServiceCategory? category,
    List<ServiceCategory>? categories,
    bool fresh = false,
    Future<void>? cancelled,
  }) async => Right(filter(_content.read(), query, category));

  static ServiceCatalogue filter(
    ServiceCatalogue all,
    String query,
    ServiceCategory? category,
  ) {
    final text = query.trim().toLowerCase();
    return ServiceCatalogue(
      categories: all.categories,
      services: all.services
          .where(
            (item) =>
                (category == null || item.category == category) &&
                [
                  item.name,
                  item.arabicName,
                  ...item.keywords,
                ].any((s) => s.toLowerCase().contains(text)),
          )
          .toList(),
    );
  }
}
