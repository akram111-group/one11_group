import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'visa_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class VisaRemoteDataSource {
  @factoryMethod
  factory VisaRemoteDataSource(Dio dio, Configuration configuration) =>
      _VisaRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('program-calculator/nationality')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> countries();
  @POST('timatic/document-check')
  @Extra({AuthInterceptor.skipAuth: true})
  Future<HttpResponse<dynamic>> check(@Body() Map<String, dynamic> body);
}
