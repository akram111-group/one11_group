import 'dart:async';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/features/home/data/datasources/home_remote_datasource.dart';
import 'package:one11_group/features/home/data/datasources/local/home_design_content.dart';
import 'package:one11_group/features/home/data/repositories/home_repository_impl.dart';
import 'package:one11_group/features/home/domain/repositories/home_repository.dart';
import 'package:one11_group/injection.dart';

class HomeFixtureConfiguration implements Configuration {
  @override
  String get baseUrl => 'https://home-fixture.invalid/api/';
}

/// Isolated HTTP adapter: exercises the real generated client and repository.
/// Never reaches the live server or changes the signed-in account.
class HomeFixtureAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  bool failSearch = false;
  bool failHome = false;
  Future<ResponseBody> Function(RequestOptions)? handler;

  static Map<String, dynamic> service(
    int id,
    String slug,
    String name,
    String arabic,
  ) => {
    'id': id,
    'slug': slug,
    'en_name': name,
    'ar_name': arabic,
    'image': null,
    'mobile_image': null,
    'route': null,
    'is_popular': 1,
    'is_quick_access': 1,
  };
  static List<Map<String, dynamic>> get cards => [
    service(
      3,
      'citizenship-by-investment',
      'Citizenship by Investment',
      'المواطنة عن طريق الاستثمار',
    ),
    service(6, 'document-attestation', 'Document Attestation', 'تصديق الوثائق'),
    service(13, 'real-estate', 'Real Estate', 'العقارات'),
    service(42, 'visa-application', 'Visa Application', 'تقديم على فيزا'),
  ];
  static ResponseBody json(Object? value, {int status = 200}) =>
      ResponseBody.fromString(
        jsonEncode(value),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (handler != null) return handler!(options);
    if (options.queryParameters.containsKey('search')) {
      if (failSearch) return json({'message': 'Unavailable'}, status: 503);
      final query = options.queryParameters['search'].toString();
      final page = options.queryParameters['page'] as int;
      final empty = query == 'empty';
      final rows = empty
          ? <Map<String, dynamic>>[]
          : [
              for (
                var id = page == 1 ? 100 : 109;
                id <= (page == 1 ? 109 : 110);
                id++
              )
                service(
                  id,
                  'passport-renewal-$id',
                  'Passport Renewal $id',
                  'تجديد جواز السفر $id',
                ),
            ];
      return json({
        'services': rows,
        'pagination': {
          'page': page,
          'limit': 10,
          'total': empty ? 0 : 11,
          'has_more': !empty && page == 1,
        },
      });
    }
    if (failHome) return json({'message': 'Unavailable'}, status: 503);
    return json({'services': cards});
  }

  @override
  void close({bool force = false}) {}
}

class HomeBackendFixture {
  HomeBackendFixture() {
    dio = Dio(
      BaseOptions(
        baseUrl: configuration.baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = adapter;
    repository = HomeRepositoryImpl(
      HomeRemoteDataSource(dio, configuration),
      configuration,
      HomeDesignContent(),
      auth,
    );
  }
  final configuration = HomeFixtureConfiguration();
  final auth = AuthBloc(storage: TokenStorage(const FlutterSecureStorage()));
  final adapter = HomeFixtureAdapter();
  late final Dio dio;
  late final HomeRepositoryImpl repository;
  Future<void> install() async {
    await getIt.unregister<HomeRepository>();
    getIt.registerSingleton<HomeRepository>(repository);
  }

  void close() {
    dio.close(force: true);
    unawaited(auth.close());
  }
}
