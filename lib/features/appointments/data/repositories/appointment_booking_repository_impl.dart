import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../account/domain/entities/account_overview.dart';
import '../../../account/domain/repositories/account_repository.dart';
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
    this.account,
    this.applications,
    this.calendar,
    this.auth,
    this.clock,
  ) : _revision = auth.revision;

  final AppointmentsRemoteDataSource remote;
  final AccountRepository account;
  final ApplicationsRepository applications;
  List<AppointmentAgent>? _agents;
  bool _clientVerified = false;
  final AppointmentsRepository calendar;
  final AuthBloc auth;
  final AppointmentsClock clock;
  final int _revision;
  bool _busy = false, _finished = false;
  bool get _current =>
      auth.state == AuthStatus.authenticated && auth.revision == _revision;

  static const _cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
  static const _missing = ServerFailure(errorCode: ServerErrorCode.notFound);
  static const _invalid = ServerFailure(errorCode: ServerErrorCode.wrongInput);

  @override
  Future<Either<Failure, AccountOverview>> formProfile() async {
    if (!_current) return const Left(_cancelled);
    final result = await account.getOverview(reuseRecent: true);
    if (!_current) return const Left(_cancelled);
    return result.map((profile) {
      _clientVerified =
          profile.userId != null && profile.roles.contains('Client');
      return profile;
    });
  }

  @override
  Future<Either<Failure, AccountOverview>> client() async {
    if (!_current) return const Left(_cancelled);
    _clientVerified = false;
    final profile = await account.getOverview();
    if (!_current) return const Left(_cancelled);
    return profile.flatMap((value) {
      if (value.userId == null || !value.roles.contains('Client')) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.forbidden));
      }
      _clientVerified = true;
      return Right(value);
    });
  }

  @override
  Future<Either<Failure, List<AppointmentAgent>>> agents() async {
    if (!_current || _finished) return const Left(_cancelled);
    if (!_clientVerified) {
      // The schedule form can open the picker before the review page loads.
      final access = await client();
      final failure = access.fold<Failure?>((f) => f, (_) => null);
      if (failure != null) return Left(failure);
    }
    if (!_current || _finished) return const Left(_cancelled);
    if (_agents case final cached?) return Right(cached);
    final result = await request(() async {
      final data = row(
        apiBody(
          await remote.agents({AuthInterceptor.expectedRevision: _revision}),
        ),
      );
      if (data['success'] != true) throw const FormatException();
      // Keep only the two selector fields, in website order, for this form.
      final options = <int, AppointmentAgent>{};
      for (final user in rows(data['data'])) {
        final id = int.tryParse('${user['id']}');
        final name = stringField(user['name']);
        if (id == null || id <= 0 || name.isEmpty || name == 'null') continue;
        options.putIfAbsent(id, () => (id: id, name: name));
      }
      return List<AppointmentAgent>.unmodifiable(options.values);
    });
    if (!_current) return const Left(_cancelled);
    return result.map((items) {
      if (items.isNotEmpty) _agents = items;
      return items;
    });
  }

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
    // ApplicationsRepository verifies the Client role before returning rows.
    _clientVerified = owned.isRight();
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
  Future<Either<Failure, Unit>> _verifyOriginal(
    Appointment original, {
    required bool requestSameAgent,
  }) async {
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
            (requestSameAgent &&
                (!current.canRequestSameAgent ||
                    current.advisorId != original.advisorId)) ||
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
      if (slot.agent != null && _agents?.contains(slot.agent) != true) {
        return const Left(_invalid);
      }
      if (slot.applicationId == null) {
        final access = await client();
        final failure = access.fold<Failure?>((f) => f, (_) => null);
        if (failure != null) return Left(failure);
      } else {
        final owned = await options(original: slot.original);
        final access = owned.fold<Failure?>(
          (f) => f,
          (items) => items.any((app) => app.id == slot.applicationId.toString())
              ? null
              : _missing,
        );
        if (access != null) return Left(access);
      }
      final original = slot.original;
      if (original != null) {
        final check = await _verifyOriginal(
          original,
          requestSameAgent: slot.requestSameAgent,
        );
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
            if (original == null && slot.applicationId != null)
              'application_id': slot.applicationId,
            // The API creates one row per ID and none for an empty array.
            if (slot.agent case final agent?) 'admin_id': [agent.id],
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
