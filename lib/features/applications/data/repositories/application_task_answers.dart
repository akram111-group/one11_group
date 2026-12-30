import 'package:dio/dio.dart';
import '../models/programme_tasks.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../appointments/data/services/appointments_clock.dart';
import '../../../appointments/domain/entities/appointment.dart';
import '../../domain/entities/application.dart';
import '../../domain/repositories/applications_repository.dart';

enum AnswerResult { saved, changed, invalid, unavailable, uncertain }

/// One instance per application detail. These writes are not idempotent.
@injectable
class ApplicationTaskAnswers {
  ApplicationTaskAnswers(this._dio, this._apps, this._auth, this._clock)
    : _revision = _auth.revision;

  final Dio _dio;
  final ApplicationsRepository _apps;
  final AuthBloc _auth;
  final AppointmentsClock _clock;
  final int _revision;
  bool _busy = false;
  final _attempts = <(String, int, int, int?, TaskReview), AnswerResult>{};

  bool get active =>
      _auth.state == AuthStatus.authenticated && _auth.revision == _revision;

  AnswerResult? previous(String id, ApplicationTask task) =>
      _attempts[(id, task.stageId, task.id, task.formId, task.review)];

  List<DateTime> available(ApplicationTask task) {
    final now = _clock.now().toUtc().add(AppointmentDates.officeOffset);
    return task.slots.where((slot) => slot.isAfter(now)).toList();
  }

  Future<AnswerResult> submit(
    String id,
    ApplicationTask task, {
    String text = '',
    DateTime? slot,
  }) async {
    final key = (id, task.stageId, task.id, task.formId, task.review);
    if (!active || _busy || _attempts.containsKey(key) || !task.canRespond) {
      return AnswerResult.changed;
    }
    final appointment = task.responseType == TaskResponseType.appointment;
    if (appointment
        ? text.isNotEmpty || !available(task).contains(slot)
        : text.trim().isEmpty || slot != null) {
      return AnswerResult.invalid;
    }
    _busy = true;
    try {
      // Fetch through the Client ownership check, including the released stage.
      final result = await _apps.getApplication(
        id,
        familyRoot: task.familyRoot,
      );
      if (!active) return AnswerResult.changed;
      final record = result.fold((_) => null, (record) => record);
      if (record == null || record.progressUnavailable) {
        return AnswerResult.unavailable;
      }
      final fresh = record.stages
          .expand((stage) => stage.tasks)
          .where((q) => q.matches(task))
          .firstOrNull;
      if (record.id != id ||
          fresh == null ||
          !fresh.canRespond ||
          fresh.responseType != task.responseType ||
          fresh.review != task.review ||
          (fresh.responseType == TaskResponseType.select &&
              !fresh.choices.any(
                (choice) =>
                    choice.en == text.trim() || choice.ar == text.trim(),
              )) ||
          fresh.title != task.title ||
          fresh.arabicTitle != task.arabicTitle ||
          fresh.meeting != task.meeting ||
          fresh.location != task.location ||
          (appointment &&
              (fresh.meeting == null || !available(fresh).contains(slot)))) {
        return AnswerResult.changed;
      }
      final stamp = slot?.toIso8601String();
      final programme = fresh.formId != null;
      // Programme forms use the English option as the submitted value on web.
      var value = text.trim();
      if (programme && fresh.responseType == TaskResponseType.select) {
        final selected = fresh.choices
            .where((choice) => choice.en == value || choice.ar == value)
            .singleOrNull;
        if (selected == null || !task.choices.contains(selected)) {
          return AnswerResult.changed;
        }
        value = selected.en;
      }
      final data = FormData.fromMap(
        programme
            ? {...programmeFields(id, fresh), 'answer': value}
            : {
                'whitepagequestion_ids[0]': fresh.id.toString(),
                'answer[0]': appointment ? fresh.meeting!.name : text.trim(),
                'address[0]': appointment ? fresh.location : '',
                'date[0]': stamp?.substring(0, 10) ?? '',
                'time[0]': stamp?.substring(11, 16) ?? '',
              },
      );
      // A timeout can occur after insertion. Only validation errors permit
      // an immediate correction and resubmission.
      _attempts[key] = AnswerResult.uncertain;
      try {
        final response = await _dio.post<dynamic>(
          programme
              ? 'programms-forms-answers'
              : 'submit-answer/${fresh.stageId}',
          data: data,
          options: Options(
            followRedirects: false,
            extra: {
              AuthInterceptor.requiresAuth: true,
              AuthInterceptor.expectedRevision: _revision,
            },
          ),
        );
        if (!active) return AnswerResult.changed;
        final body = response.data;
        if (programme) {
          if (response.statusCode == 201 && programmeSaved(body, id, fresh)) {
            return _attempts[key] = AnswerResult.saved;
          }
          return AnswerResult.uncertain;
        }
        if (response.statusCode == 200 &&
            body is ApiRow &&
            body['errors'] == null &&
            body['error'] == null &&
            body['success'] != false &&
            (body['success'] == true ||
                body['message'] == 'Successfully saved your answers!')) {
          return _attempts[key] = AnswerResult.saved;
        }
      } on DioException catch (error) {
        if (error.response?.statusCode == 422 && active) {
          _attempts.remove(key);
          return AnswerResult.invalid;
        }
      }
      return AnswerResult.uncertain;
    } finally {
      _busy = false;
    }
  }
}
