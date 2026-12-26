import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/service_detail.dart';
import '../../domain/entities/service_slug.dart';
import '../../domain/repositories/service_detail_repository.dart';
import '../datasources/services_remote_datasource.dart';

@LazySingleton(as: ServiceDetailRepository)
class ServiceDetailRepositoryImpl extends BaseRepositoryImpl
    implements ServiceDetailRepository {
  ServiceDetailRepositoryImpl(this.remote);
  final ServicesRemoteDataSource remote;

  @override
  Future<Either<Failure, ServiceDetail>> getDetail(String slug) =>
      request(() async {
        if (!ServiceSlug.valid(slug)) {
          throw const FormatException('Invalid service slug');
        }
        final data = row(apiBody(await remote.detail(slug)));
        positiveId(data['id']);
        if (data['slug'] != null && data['slug'] != slug) {
          throw const FormatException('Unexpected service');
        }
        final detail = ServiceDetail(
          name: requiredText(plainText(data['name'])),
          intro: plainText(data['intro']),
          description: plainText(data['description']),
          steps: plainText(data['stepsProcedure']),
        );
        if (detail.intro.isEmpty &&
            detail.description.isEmpty &&
            detail.steps.isEmpty) {
          throw const FormatException('Missing service content');
        }
        return detail;
      });

  @override
  Future<Either<Failure, List<DictionaryCountry>>> getDictionary() =>
      request(() async {
        final data = row(apiBody(await remote.dictionary()));
        final ids = <int>{};
        final countries = <DictionaryCountry>[];
        for (final item in rows(data['data'])) {
          if (item['deleted_at'] != null ||
              (item['status'] != null && item['status'] != 'active')) {
            continue;
          }
          final id = positiveId(item['id']);
          DictionaryText field(String key) => DictionaryText(
            plainText(item['en_$key']),
            plainText(item['ar_$key']),
          );
          final name = field('country_name');
          if (name.label(false).isEmpty || !ids.add(id)) {
            throw const FormatException('Invalid country');
          }
          countries.add(
            DictionaryCountry(
              id: id,
              name: name,
              acquisition: field('get_nationality'),
              loss: field('lose_nationality'),
              sources: plainText(item['bibliography']),
            ),
          );
        }
        return List<DictionaryCountry>.unmodifiable(countries);
      });
}
