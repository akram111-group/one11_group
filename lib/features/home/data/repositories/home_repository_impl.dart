import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/utils/files/profile_image_url.dart';
import '../../domain/entities/home_overview.dart';
import '../../../services/domain/entities/service_slug.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_datasource.dart';
import '../datasources/local/home_design_content.dart';

@LazySingleton(as: HomeRepository)
class HomeRepositoryImpl extends BaseRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl(
    this.remote,
    this.configuration,
    this.marketing,
    this.auth,
  );
  final HomeRemoteDataSource remote;
  final Configuration configuration;
  // Approved static marketing numbers until the backend supplies their source.
  final HomeDesignContent marketing;
  final AuthCubit auth;
  static const pageSize = 10;

  List<HomeService> _services(dynamic raw, {int? limit}) {
    if (raw is! Map || raw['services'] is! List) {
      throw const FormatException('Invalid Home catalogue');
    }
    // Check the server page before collapsing any duplicate card.
    if (limit != null && (raw['services'] as List).length > limit) {
      throw const FormatException('Invalid search page size');
    }
    final result = <HomeService>[];
    final ids = <int>{};
    final slugs = <String>{};
    for (final value in raw['services'] as List) {
      if (value is! Map) throw const FormatException('Invalid Home service');
      final id = value['id'], slug = value['slug'];
      final en = value['en_name'], ar = value['ar_name'];
      if (id is! int ||
          id <= 0 ||
          slug is! String ||
          !ServiceSlug.valid(slug) ||
          en is! String ||
          en.trim().isEmpty ||
          (ar != null && ar is! String) ||
          !ids.add(id) ||
          !slugs.add(slug)) {
        throw const FormatException('Invalid Home service fields');
      }
      final base = Uri.parse(configuration.baseUrl);
      final image =
          profileImageUrl(value['mobile_image'], base) ??
          profileImageUrl(value['image'], base);
      result.add(
        HomeService(
          id: id,
          slug: slug,
          englishName: en.trim(),
          arabicName: ar is String ? ar.trim() : '',
          image: image,
        ),
      );
    }
    return ServiceSlug.distinct(result, (s) => s.slug);
  }

  @override
  Future<Either<Failure, HomeOverview>> getOverview({bool fresh = false}) =>
      request(() async {
        final revision = auth.revision;
        final response = await remote.quickAccess(1, 4, fresh ? 1 : null);
        if (response.response.statusCode != 200) {
          throw const FormatException('Invalid Home status');
        }
        if (revision != auth.revision) {
          throw const FormatException('Home session changed');
        }
        return marketing.read().withServices(_services(response.data));
      });

  @override
  Future<Either<Failure, HomeServicePage>> searchServices(
    String query, {
    int page = 1,
  }) => request(() async {
    if (query.trim().isEmpty || page < 1) {
      throw const FormatException('Invalid search');
    }
    final revision = auth.revision;
    final response = await remote.search(query.trim(), pageSize, page);
    if (revision != auth.revision) {
      throw const FormatException('Home search session changed');
    }
    if (response.response.statusCode != 200) {
      throw const FormatException('Invalid search status');
    }
    final services = _services(response.data, limit: pageSize);
    final pagination = (response.data as Map)['pagination'];
    if (pagination is! Map ||
        pagination['page'] != page ||
        pagination['has_more'] is! bool ||
        pagination['limit'] != pageSize ||
        pagination['total'] is! int ||
        (pagination['total'] as int) < 0 ||
        (services.isEmpty && pagination['has_more'] == true)) {
      throw const FormatException('Invalid search pagination');
    }
    return HomeServicePage(
      services: services,
      page: page,
      hasMore: pagination['has_more'] as bool,
    );
  });
}
