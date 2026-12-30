import 'dart:math';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../account/data/models/profile_model.dart';
import '../../../applications/data/repositories/application_files.dart';
import '../../domain/entities/appointment_schedule.dart';
import '../../domain/entities/appointment_request.dart';
import '../services/appointments_clock.dart';

/// One instance per form. A public service submission links the application
/// by email and mobile, independently of the current bearer token.
@injectable
class AppointmentScheduleRepository extends BaseRepositoryImpl {
  AppointmentScheduleRepository(this.dio, this.auth, this.clock)
    : revision = auth.revision;
  final Dio dio;
  final AuthBloc auth;
  final AppointmentsClock clock;
  final int revision;
  ScheduleOptions? _options;
  bool _sent = false;
  bool get current =>
      auth.state == AuthStatus.authenticated && auth.revision == revision;
  bool get sent => _sent;
  static const _invalid = ServerFailure(errorCode: ServerErrorCode.wrongInput);

  Options _public() =>
      Options(followRedirects: false, extra: {AuthInterceptor.skipAuth: true});
  Future<ApiRow> _get(String path, {bool profile = false}) async {
    final result = await dio.get<dynamic>(
      path,
      options: profile
          ? Options(
              followRedirects: false,
              extra: {
                AuthInterceptor.requiresAuth: true,
                AuthInterceptor.expectedRevision: revision,
              },
            )
          : _public(),
    );
    if (!current || result.statusCode != 200) throw const FormatException();
    return row(result.data);
  }

  Future<int> _limit() async {
    try {
      final data = await _get('service-form/upload-limits');
      return min(
        ApplicationFile.limit,
        positiveId(data['max_upload_size_bytes']),
      );
    } on Exception {
      return ApplicationFile.limit;
    }
  }

  Future<Either<Failure, ScheduleOptions>> load() => request(() async {
    if (!current || _sent) throw const FormatException();
    final results = await Future.wait<Object>([
      _get('appointment-form'),
      _get('profile', profile: true),
      _limit(),
    ]);
    final form = row(results[0]), identity = row(results[1]);
    final limit = results[2] as int;
    final profile = ProfileModel(
      row(identity['data']),
      Uri.parse(dio.options.baseUrl),
    );
    final services = rows(form['services'])
        .map(
          (s) => (
            id: positiveId(s['id']),
            label: requiredText(s['name']),
            slug: requiredText(s['slug']),
          ),
        )
        .toList(growable: false);
    final countries = <ScheduleCountry>{};
    for (final c in rows(form['countryCodes'])) {
      for (final raw in '${c['callingCodes']}'.split(',')) {
        final dial = raw.replaceAll(RegExp(r'[+\s-]'), '');
        if (!RegExp(r'^\d{1,6}$').hasMatch(dial)) continue;
        countries.add((
          name: requiredText(c['name']),
          iso: stringField(c['alpha2Code']),
          dial: dial,
        ));
      }
    }
    if (services.isEmpty || countries.isEmpty || !current) {
      throw const FormatException();
    }
    return _options = ScheduleOptions(
      services: List.unmodifiable(services),
      countries: List.unmodifiable(countries),
      firstName: profile.firstName.trim(),
      lastName: profile.lastName.trim(),
      email: profile.email.trim(),
      mobile: profile.mobile.trim(),
      areaCode: profile.areaCode.trim(),
      maxBytes: limit,
      canLink: profile.roles.contains('Client'),
    );
  });

  // This service requires the same key on every attempt for a single form.
  late final _submissionKey = List.generate(
    32,
    (_) => _random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
  late final _random = Random.secure();

  Future<Either<Failure, String>> submit(
    ScheduleRequest draft,
    ApplicationFile? file,
  ) async {
    final options = _options;
    if (!current ||
        _sent ||
        options == null ||
        !draft.validFor(options, clock.now()) ||
        (file != null && !file.validFor(options.maxBytes))) {
      return const Left(_invalid);
    }
    _sent = true;
    final response = await request(() async {
      final time = draft.officeTime.toIso8601String();
      final data = FormData.fromMap({
        'service_id': draft.service.id,
        'app_type': 'indiv',
        'isappointment': '1',
        'contact_method': draft.method.name,
        'firstName': draft.firstName,
        'lastName': draft.lastName,
        'email': draft.email,
        'countryCode': draft.country.dial,
        'mobile': draft.mobile,
        'date': time.substring(0, 10),
        'time': time.substring(11, 16),
        if (draft.method == MeetingType.physical && draft.location.isNotEmpty)
          'location': draft.location,
        if (draft.notes.isNotEmpty) 'additionalInformation': draft.notes,
        if (file != null)
          'document': file.multipart(maxBytes: options.maxBytes),
        if (draft.service.slug == 'saint-kitts-and-nevis-biometrics')
          'submission_key': _submissionKey,
      });
      final result = await dio.post<dynamic>(
        'service-form',
        data: data,
        options: _public(),
      );
      final body = row(result.data);
      if (!current ||
          result.statusCode != 200 ||
          body['success'] != true ||
          body['errors'] != null ||
          body['error'] != null) {
        throw const FormatException();
      }
      final reference = body['app_main_id'];
      return reference is int
          ? positiveId(reference).toString()
          : requiredText(reference);
    });
    // Only an explicit rejection is safe to edit and retry.
    response.fold((failure) {
      if (failure case ServerFailure(statusCode: 422)) _sent = false;
    }, (_) {});
    return response;
  }
}
