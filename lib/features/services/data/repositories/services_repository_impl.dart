import '../../../../core/data/utils/network/request_cancellation.dart';
import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';

import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/utils/files/profile_image_url.dart';
import '../../domain/entities/service_catalogue.dart';
import '../../domain/entities/service_slug.dart';
import '../../domain/repositories/services_repository.dart';
import '../datasources/services_remote_datasource.dart';
import '../service_list_cache.dart';

@LazySingleton(as: ServicesRepository)
class ServicesRepositoryImpl extends BaseRepositoryImpl
    implements ServicesRepository, ServiceListCache<ServiceCatalogue> {
  ServicesRepositoryImpl(this.remote, this.configuration, this.auth);
  final ServicesRemoteDataSource remote;
  final Configuration configuration;
  final AuthBloc auth;

  @override
  String get cacheNamespace => configuration.baseUrl;
  @override
  bool get guest => auth.state == AuthStatus.unauthenticated;
  ServiceCatalogue? _lastPublic;

  @override
  ServiceCatalogue readSnapshot(Map<String, dynamic> json) => _catalogue(
    (json['services'] as List).cast<Map>(),
    _categories((json['categories'] as List).cast<Map>()),
  );

  @override
  Map<String, dynamic>? publicSnapshot(ServiceCatalogue data) {
    if (!guest || !identical(data, _lastPublic)) return null;
    return {
      'saved': DateTime.now().millisecondsSinceEpoch,
      'categories': [
        for (final category in data.categories)
          {
            'id': category.id,
            'en_name': category.english,
            'ar_name': category.arabic,
          },
      ],
      'services': [
        for (final service in data.services)
          {
            'id': service.serviceId,
            'slug': service.id,
            'en_name': service.name,
            'ar_name': service.arabicName,
            'image': serviceImageReference(service.image, cacheNamespace),
            'category_id': service.category.id,
            'is_popular': service.featured,
          },
      ],
    };
  }

  @override
  Future<Either<Failure, ServiceCatalogue>> getCatalogue({
    String query = '',
    ServiceCategory? category,
    List<ServiceCategory>? categories,
    bool fresh = false,
    Future<void>? cancelled,
  }) => request(() async {
    final revision = auth.revision;
    final search = query.trim();
    final token = cancelWhen(cancelled);
    final responses = await Future.wait([
      remote.services(
        search.isEmpty ? null : search,
        category?.id,
        fresh ? 1 : null,
        token,
      ),
      if (categories == null || fresh) remote.categories(token),
    ]);
    if (auth.revision != revision) {
      throw const FormatException('Catalogue session changed');
    }
    final filters = responses.length == 2
        ? _categories(_rows(responses.last, 'categories'))
        : categories!;
    final data = _catalogue(_rows(responses.first, 'services'), filters);
    if (guest &&
        search.isEmpty &&
        category == null &&
        responses.length == 2 &&
        responses.every(
          (r) => anonymousRequest(r.response.requestOptions.headers),
        )) {
      _lastPublic = data;
    }
    return data;
  });

  ServiceCatalogue _catalogue(
    Iterable<Map> rows,
    List<ServiceCategory> filters,
  ) {
    final byId = {for (final filter in filters) filter.id: filter};
    final base = Uri.parse(configuration.baseUrl);
    final ids = <int>{};
    final slugs = <String>{};
    final items = <CatalogueService>[];
    for (final row in rows) {
      final id = row['id'];
      final slug = row['slug'];
      final rawCategory = row['category_id'];
      if (id is! int ||
          id <= 0 ||
          !ids.add(id) ||
          slug is! String ||
          !ServiceSlug.valid(slug) ||
          !slugs.add(slug) ||
          (rawCategory != null &&
              rawCategory is! int &&
              rawCategory is! String)) {
        throw const FormatException('Invalid service row');
      }
      // Information is a virtual filter. Its two rows have null category_id.
      final info = slug == 'country-dictionary' || slug == 'visa-information';
      final group =
          byId[info ? 'information' : rawCategory?.toString()] ??
          ServiceCategory.other;
      final popular = row['is_popular'];
      items.add(
        CatalogueService(
          id: slug,
          serviceId: id,
          name: _name(row['en_name']),
          arabicName: _arabic(row['ar_name']),
          category: group,
          featured: popular == true || popular == 1 || popular == '1',
          image: serviceCardImage(row, base),
          action: slug == 'visa-information'
              ? ServiceAction.visaInformation
              : ServiceAction.details,
        ),
      );
    }
    return ServiceCatalogue(
      services: ServiceSlug.distinct(items, (s) => s.id),
      categories: filters,
    );
  }

  Iterable<Map> _rows(HttpResponse<dynamic> response, String key) sync* {
    final data = response.data;
    if (response.response.statusCode != 200 ||
        data is! Map ||
        data[key] is! List) {
      throw FormatException('Invalid $key response');
    }
    for (final item in data[key] as List) {
      if (item is! Map) throw FormatException('Invalid $key item');
      yield item;
    }
  }

  List<ServiceCategory> _categories(Iterable<Map> rows) {
    final seen = <String>{};
    final result = <ServiceCategory>[];
    for (final row in rows) {
      final id = row['id'].toString();
      if ((id != 'information' && !RegExp(r'^[1-9][0-9]*$').hasMatch(id)) ||
          !seen.add(id)) {
        throw const FormatException('Invalid category ID');
      }
      result.add(
        ServiceCategory(
          id,
          english: _name(row['en_name']),
          arabic: _arabic(row['ar_name']),
        ),
      );
    }
    return result;
  }

  String _name(Object? value) {
    if (value is! String || value.trim().isEmpty) {
      throw const FormatException('Invalid English name');
    }
    return value.trim();
  }

  String _arabic(Object? value) {
    if (value != null && value is! String) {
      throw const FormatException('Invalid Arabic name');
    }
    return (value as String?)?.trim() ?? '';
  }
}
