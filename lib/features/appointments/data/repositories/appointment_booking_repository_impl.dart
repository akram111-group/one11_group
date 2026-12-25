import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../applications/domain/entities/application.dart';
import '../../../applications/domain/repositories/applications_repository.dart';
import '../../domain/entities/appointment.dart';
import '../../domain/entities/appointment_request.dart';
import '../../domain/repositories/appointment_booking_repository.dart';
import '../../domain/repositories/appointments_repository.dart';
import '../datasources/appointments_remote_datasource.dart';
import '../services/appointments_clock.dart';

/// One instance per form. The server inserts a row even on reschedule.
@Injectable(as: AppointmentBookingRepository)
class AppointmentBookingRepositoryImpl extends BaseRepositoryImpl
    implements AppointmentBookingRepository {
  AppointmentBookingRepositoryImpl(
    this.remote,
    this.applications,
    this.calendar,
    this.auth,
    this.clock,
  ) : _revision = auth.revision;

  final AppointmentsRemoteDataSource remote;
  final ApplicationsRepository applications;
  final AppointmentsRepository calendar;
  final AuthCubit auth;
  final AppointmentsClock clock;
  final int _revision;
  bool _busy = false, _finished = false;
  bool get _current =>
      auth.state == AuthStatus.authenticated && auth.revision == _revision;

  static const _cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
  static const _missing = ServerFailure(errorCode: ServerErrorCode.notFound);
  static const _invalid = ServerFailure(errorCode: ServerErrorCode.wrongInput);

  @override
  Future<Either<Failure, List<ApplicationRecord>>> options({
    Appointment? original,
  }) async {
    if (!_current) return const Left(_cancelled);
    if (original != null && !original.canRequestChange(clock.now())) {
      return const Left(_missing);
    }
    final owned = await applications.getApplications();
    if (!_current) return const Left(_cancelled);
    if (original == null) return owned;
    return owned.flatMap((items) {
      final selected = items
          .where((app) => app.id == original.applicationId.toString())
          .firstOrNull;
      return selected == null ? const Left(_missing) : Right([selected]);
    });
  }

  // Refresh independently of the displayed calendar. An unknown appointment ID
  // on this endpoint silently creates a fresh request instead of returning 404.
  Future<Either<Failure, Unit>> _verifyOriginal(Appointment original) async {
    final list = await calendar.getList(refresh: true);
    return list.fold((failure) async => Left(failure), (items) async {
      final event = items.where((item) => item.id == original.id).firstOrNull;
      if (event == null ||
          !event.linked ||
          event.mainId != original.mainId ||
          event.subId != original.subId ||
          event.startsAtUtc != original.startsAtUtc) {
        return const Left(_missing);
      }
      final detail = await calendar.getDetails(event);
      return detail.flatMap((current) {
        if (current.applicationId != original.applicationId ||
            current.startsAtUtc != original.startsAtUtc ||
            current.status != original.status ||
            !current.canRequestChange(clock.now())) {
          return const Left(_missing);
        }
        return const Right(unit);
      });
    });
  }

  @override
  Future<Either<Failure, AppointmentRequestResult>> submit(
    AppointmentRequest slot,
  ) async {
    if (!_current || _busy || _finished) return const Left(_cancelled);
    if (!slot.validAt(clock.now())) return const Left(_invalid);
    _busy = true;
    try {
      final owned = await options(original: slot.original);
      final access = owned.fold<Failure?>(
        (f) => f,
        (items) => items.any((app) => app.id == slot.applicationId.toString())
            ? null
            : _missing,
      );
      if (access != null) return Left(access);
      final original = slot.original;
      if (original != null) {
        final check = await _verifyOriginal(original);
        final failure = check.fold<Failure?>((f) => f, (_) => null);
        if (failure != null) return Left(failure);
      }
      if (!_current) return const Left(_cancelled);
      if (!slot.validAt(clock.now())) return const Left(_invalid);
      final timestamp = slot.officeTime.toIso8601String();
      final result = await request(() async {
        final response = await remote.requestSlot(
          original == null ? 0 : positiveId(original.id),
          {
            if (original == null) 'application_id': slot.applicationId,
            'date': timestamp.substring(0, 10),
            'time': timestamp.substring(11, 16),
            'type': switch (slot.type) {
              MeetingType.virtual => 'Virtual',
              MeetingType.physical => 'Physical',
              MeetingType.phone => 'Phone',
            },
            if (slot.type == MeetingType.physical)
              'location': slot.location.trim(),
          },
          {AuthInterceptor.expectedRevision: _revision},
        );
        final body = row(apiBody(response));
        return switch (body['success']) {
          true when body['errors'] == null && body['error'] == null =>
            AppointmentRequestResult.submitted,
          false => AppointmentRequestResult.rejected,
          _ => AppointmentRequestResult.uncertain,
        };
      });
      if (!_current) return const Left(_cancelled);
      // A lost response may follow a successful insert. Never retry automatically.
      final outcome = result.fold((failure) {
        if (failure case ServerFailure(
          statusCode: final int code,
        ) when code >= 400 && code < 500 && code != 408) {
          return AppointmentRequestResult.rejected;
        }
        return AppointmentRequestResult.uncertain;
      }, (value) => value);
      _finished = outcome != AppointmentRequestResult.rejected;
      return Right(outcome);
    } finally {
      _busy = false;
    }
  }
}
