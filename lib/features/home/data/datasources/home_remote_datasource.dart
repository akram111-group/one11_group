import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';

part 'home_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class HomeRemoteDataSource {
  @factoryMethod
  factory HomeRemoteDataSource(Dio dio, Configuration configuration) =>
      _HomeRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  // Public route; an unlocked saved session may add assigned services.
  @GET('services')
  Future<HttpResponse<dynamic>> quickAccess(
    @Query('quick_access') int quickAccess,
    @Query('limit') int limit,
    @Query('fresh') int? fresh,
  );

  @GET('services')
  Future<HttpResponse<dynamic>> search(
    @Query('search') String query,
    @Query('limit') int limit,
    @Query('page') int page,
    @CancelRequest() CancelToken? cancelToken,
  );
}
