import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';

part 'appointments_remote_datasource.g.dart';

@lazySingleton
@RestApi(baseUrl: '')
abstract class AppointmentsRemoteDataSource {
  @factoryMethod
  factory AppointmentsRemoteDataSource(Dio dio, Configuration configuration) =>
      _AppointmentsRemoteDataSource(
        dio,
        baseUrl: configuration.baseUrl,
        errorLogger: null,
      );

  @GET('calendar')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> calendar(
    @Extras() Map<String, dynamic> session,
  );

  @GET('all-applications-appointment')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> clientAppointments(
    @Extras() Map<String, dynamic> session,
  );

  @GET('appointment-details')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> details(
    @Query('appointmentId') int appointmentId,
    @Query('appMainId') String? mainId,
    @Query('appSubId') String? subId,
    @Extras() Map<String, dynamic> session,
  );

  @GET('admin-users')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> agents(@Extras() Map<String, dynamic> session);

  @PUT('appointments/{id}')
  @Extra({AuthInterceptor.requiresAuth: true})
  Future<HttpResponse<dynamic>> requestSlot(
    @Path('id') int id,
    @Body() Map<String, dynamic> body,
    @Extras() Map<String, dynamic> session,
  );
}
