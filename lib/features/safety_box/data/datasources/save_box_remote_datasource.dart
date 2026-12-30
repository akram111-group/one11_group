import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../../core/data/utils/configuration.dart';
import '../../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'save_box_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class SaveBoxRemoteDataSource {
  @factoryMethod
  factory SaveBoxRemoteDataSource(Dio dio, Configuration configuration) =>
      _SaveBoxRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );
  @POST('user-files')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> open(
    @Body() Map<String, dynamic> fields,
    @Extras() Map<String, dynamic> session,
  );
  @GET('pin-reset')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> requestPinReset(
    @Extras() Map<String, dynamic> session,
  );
  @POST('user-files/upload')
  @MultiPart()
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> upload(
    @Body() FormData fields,
    @Extras() Map<String, dynamic> session,
  );
  @POST('user-files/delete')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> delete(
    @Body() Map<String, dynamic> fields,
    @Extras() Map<String, dynamic> session,
  );
}
