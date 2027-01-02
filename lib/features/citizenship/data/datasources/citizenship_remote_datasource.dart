import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'citizenship_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class CitizenshipRemoteDataSource {
  @factoryMethod
  factory CitizenshipRemoteDataSource(Dio dio, Configuration configuration) =>
      _CitizenshipRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('services/citizenship-by-investment')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> overview();
  @GET('get-flag/{service_id}')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> flags(@Path('service_id') int serviceId);
}
