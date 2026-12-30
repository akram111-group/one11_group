import '../../../../core/data/utils/network/request_cancellation.dart';
import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/utils/files/profile_image_url.dart';
import '../../domain/entities/home_overview.dart';
import '../../../services/domain/entities/service_slug.dart';
import '../../../services/data/service_list_cache.dart';
import '../../domain/repositories/home_repository.dart';
import '../datasources/home_remote_datasource.dart';
import '../datasources/local/home_design_content.dart';

@LazySingleton(as: HomeRepository)
class HomeRepositoryImpl extends BaseRepositoryImpl
    implements HomeRepository, ServiceListCache<HomeOverview> {
  HomeRepositoryImpl(
    this.remote,
    this.configuration,
    this.marketing,
    this.auth,
  );
  final HomeRemoteDataSource remote;
  final Configuration configuration;
  // Service-card defaults only. The public CMS supplies hero statistics separately.
  final HomeDesignContent marketing;
  final AuthBloc auth;
  static const pageSize = 10;

  @override
  String get cacheNamespace => configuration.baseUrl;
  @override
  bool get guest => auth.state == AuthStatus.unauthenticated;
  HomeOverview? _lastPublic;

  @override
  HomeOverview readSnapshot(Map<String, dynamic> json) =>
      marketing.read().withServices(_services(json, limit: 4));

  @override
  Map<String, dynamic>? publicSnapshot(HomeOverview data) {
    if (!guest || !identical(data, _lastPublic)) return null;
    return {
      'saved': DateTime.now().millisecondsSinceEpoch,
      'services': [
        for (final service in data.services)
          {
            'id': service.id,
            'slug': service.slug,
            'en_name': service.englishName,
            'ar_name': service.arabicName,
            'image': serviceImageReference(service.image, cacheNamespace),
          },
      ],
    };
  }

  List<HomeService> _services(dynamic raw, {int? limit}) {
    if (raw is! Map || raw['services'] is! List) {
      throw const FormatException('Invalid Home catalogue');
    }
    // Check the server page before collapsing any duplicate card.
    if (limit != null && (raw['services'] as List).length > limit) {
      throw const FormatException('Invalid search page size');
    }
    final base = Uri.parse(configuration.baseUrl);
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
      final image = serviceCardImage(value, base);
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
        final data = marketing.read().withServices(_services(response.data));
        if (guest &&
            anonymousRequest(response.response.requestOptions.headers)) {
          _lastPublic = data;
        }
        return data;
      });

  @override
  Future<Either<Failure, HomeServicePage>> searchServices(
    String query, {
    int page = 1,
    Future<void>? cancelled,
  }) => request(() async {
    if (query.trim().isEmpty || page < 1) {
      throw const FormatException('Invalid search');
    }
    final revision = auth.revision;
    final response = await remote.search(
      query.trim(),
      pageSize,
      page,
      cancelWhen(cancelled),
    );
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
