import 'package:dartz/dartz.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/home_overview.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/local/home_design_content.dart';

/// Explicit design fixture. Production uses HomeRepositoryImpl.
class DesignHomeRepository extends BaseRepositoryImpl
    implements HomeRepository {
  DesignHomeRepository(this._content);
  final HomeDesignContent _content;
  @override
  Future<Either<Failure, HomeOverview>> getOverview({
    bool fresh = false,
  }) async => Right(_content.read());

  @override
  Future<Either<Failure, HomeServicePage>> searchServices(
    String query, {
    int page = 1,
    Future<void>? cancelled,
  }) async {
    const labels = {
      HomeServiceType.citizenship:
          'Citizenship by Investment المواطنة عن طريق الاستثمار',
      HomeServiceType.attestation: 'Document Attestation تصديق الوثائق',
      HomeServiceType.realEstate: 'Real Estate العقارات',
      HomeServiceType.visa: 'Visa Application تقديم على فيزا',
    };
    return Right(
      HomeServicePage(
        services: _content
            .read()
            .services
            .where(
              (s) => (labels[s.type] ?? '').toLowerCase().contains(
                query.trim().toLowerCase(),
              ),
            )
            .toList(),
        page: page,
        hasMore: false,
      ),
    );
  }
}
