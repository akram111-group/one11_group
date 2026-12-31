import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/domain/repositories/portal_access_repository.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/repositories/appointments_repository.dart';
import '../datasources/appointments_remote_datasource.dart';
import '../models/appointment_model.dart';

typedef _Events = Either<Failure, List<Appointment>>;

/// One instance per AppointmentsBloc. Calendar, selected day and List share
/// a single set of events, discarded with the screen/session.
@Injectable(as: AppointmentsRepository)
class AppointmentsRepositoryImpl extends BaseRepositoryImpl
    implements AppointmentsRepository {
  AppointmentsRepositoryImpl(this.remote, this.auth, this.access)
    : _revision = auth.revision;

  final AppointmentsRemoteDataSource remote;
  final AuthBloc auth;
  final PortalAccessRepository access;
  final int _revision;
  List<Appointment>? _events;
  bool _partial = false;
  Future<_Events>? _loading;
  static const _cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
  static const _missing = ServerFailure(errorCode: ServerErrorCode.notFound);

  bool get _current =>
      auth.state == AuthStatus.authenticated && auth.revision == _revision;
  Map<String, dynamic> get _session => {
    AuthInterceptor.expectedRevision: _revision,
  };

  Object? _data(HttpResponse<dynamic> response) {
    final body = response.data;
    if (response.response.statusCode != 200 ||
        body is! Map ||
        !body.containsKey('data') ||
        body['error'] != null ||
        body['errors'] != null) {
      throw const FormatException('Invalid appointment response');
    }
    return body['data'];
  }

  Future<_Events> _loadEvents(PortalGrant grant) async {
    final clientId = grant.clientId;
    final calendar = request(
      () async =>
          AppointmentModel.calendar(_data(await remote.calendar(_session))),
    );
    if (clientId == null) {
      _partial = false;
      return calendar;
    }
    // Run both GETs concurrently, after the same session and role check.
    final (primary, direct) = await (
      calendar,
      request(() async => _data(await remote.clientAppointments(_session))),
    ).wait;
    if (!_current) return const Left(_cancelled);
    return primary.flatMap((items) {
      _Events incomplete() {
        _partial = true;
        return Right(items);
      }

      return direct.fold(
        (failure) {
          if (failure case ServerFailure(
            errorCode: ServerErrorCode.unauthenticated ||
                ServerErrorCode.forbidden,
          )) {
            return Left(failure);
          }
          return incomplete();
        },
        (data) {
          try {
            final merged = AppointmentModel.withDirect(items, data, clientId);
            _partial = merged.partial;
            return Right(merged.items);
          } on FormatException {
            return incomplete();
          }
        },
      );
    });
  }

  Future<_Events> _fetch() async {
    final allowed = await access.check(
      PortalFeature.calendar,
      reuseGuardCheck: true,
    );
    if (!_current) return const Left(_cancelled);
    final result = await allowed.fold<Future<_Events>>(
      (failure) async => Left(failure),
      _loadEvents,
    );
    if (!_current) return const Left(_cancelled);
    result.fold((failure) {
      if (failure case ServerFailure(
        errorCode: ServerErrorCode.forbidden || ServerErrorCode.unauthenticated,
      )) {
        _events = null;
      }
    }, (items) => _events = items);
    return result;
  }

  @override
  Future<Either<Failure, List<Appointment>>> getList({
    bool refresh = false,
  }) async {
    if (!_current) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.unauthenticated),
      );
    }
    if (_loading != null) return _loading!;
    if (!refresh && _events != null) return Right(_events!);
    return _loading = _fetch().whenComplete(() => _loading = null);
  }

  @override
  Future<Either<Failure, AppointmentMonth>> getMonth(
    DateTime month, {
    bool refresh = false,
  }) async => (await getList(refresh: refresh)).map(
    (items) => AppointmentMonth(
      month: month,
      partial: _partial,
      days: {
        for (final event in items)
          if (AppointmentDates.sameMonth(month, event.displayStart))
            event.displayStart.day,
      },
    ),
  );

  @override
  Future<Either<Failure, List<Appointment>>> getDay(DateTime day) async =>
      (await getList()).map(
        (items) => items
            .where((item) => AppointmentDates.sameDay(day, item.displayStart))
            .toList(),
      );

  @override
  Future<Either<Failure, Appointment>> getDetails(Appointment event) async {
    if (!_current) return const Left(_cancelled);
    // Never accept arbitrary application numbers. Only a selected event in
    // this session's calendar may resolve details, including on retry.
    if (_events?.contains(event) != true) return const Left(_missing);
    if (!event.linked) return Right(event);
    final result = await request(() async {
      final response = await remote.details(
        int.parse(event.id),
        event.subId == null ? event.mainId : null,
        event.subId,
        _session,
      );
      return AppointmentModel.details(_data(response), event);
    });
    if (!_current || _events?.contains(event) != true) {
      return const Left(_cancelled);
    }
    return result.fold(
      (failure) => Left(failure),
      (value) => value == null ? const Left(_missing) : Right(value),
    );
  }
}
