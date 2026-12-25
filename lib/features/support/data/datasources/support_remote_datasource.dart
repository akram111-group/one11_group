import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/models/base_response.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'support_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class SupportRemoteDataSource {
  @factoryMethod
  factory SupportRemoteDataSource(Dio dio, Configuration configuration) =>
      _SupportRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('contact-us/tickets')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> tickets(
    @Extras() Map<String, dynamic> session,
  );

  @POST('contact-us/tickets')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> create(
    @Body() Map<String, dynamic> fields,
    @Extras() Map<String, dynamic> session,
  );

  // Detail route binds ticket_number, while comments binds the numeric ID.
  @GET('contact-us/tickets/{number}')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> ticket(
    @Path('number') String number,
    @Extras() Map<String, dynamic> session,
  );

  @GET('contact-us/tickets/{id}/comments')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<BaseResponse<dynamic>>> comments(
    @Path('id') String id,
    @Extras() Map<String, dynamic> session,
  );
}
