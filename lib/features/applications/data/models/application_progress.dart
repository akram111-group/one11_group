import '../../../../core/data/utils/api_fields.dart';
import '../../domain/entities/application.dart';

bool _yes(Object? flag) => flag == 1 || flag == '1' || flag == true;

// Do not normalize impossible dates or combine values from different options.
List<DateTime> _slots(ApiRow question) {
  final slots = <DateTime>{};
  for (var i = 1; i <= 3; i++) {
    final date = stringField(question['optional_date_$i']);
    final time = stringField(question['optional_time_$i']);
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) ||
        !RegExp(r'^([01]\d|2[0-3]):[0-5]\d(:00)?$').hasMatch(time)) {
      continue;
    }
    final slot = DateTime.tryParse('${date}T${time}Z');
    if (slot != null && slot.toIso8601String().startsWith(date)) {
      slots.add(slot);
    }
  }
  return List.unmodifiable(slots.toList()..sort());
}

List<ApplicationStage> applicationProgress(Object? body, int applicationId) {
  final data = row(row(body)['data']);
  if (positiveId(data['id']) != applicationId || data['deleted_at'] != null) {
    throw const FormatException('Unexpected task owner');
  }
  final result = <ApplicationStage>[];
  final seen = <int>{};
  for (final stage in rows(data['whitepages'])) {
    if (stage['deleted_at'] != null ||
        !_yes(stage['is_submitted_to_client']) ||
        _yes(stage['is_payment']) ||
        _yes(stage['is_invoice']) ||
        _yes(stage['is_proposal']) ||
        positiveId(stage['application_id']) != applicationId) {
      continue;
    }
    final id = positiveId(stage['id']);
    if (!seen.add(id)) continue;
    final tasks = <ApplicationTask>[];
    final questions = rows(
      stage['white_page_questions'] ?? stage['whitePageQuestions'] ?? const [],
    );
    int order(ApiRow item) => int.tryParse('${item["element_no"]}') ?? 0;
    questions.sort((a, b) => order(a).compareTo(order(b)));
    final ids = <int>{};
    for (final q in questions) {
      if (q['deleted_at'] != null ||
          q['type'] == 'payment' ||
          positiveId(q['whitepage_id']) != id) {
        continue;
      }
      final questionId = positiveId(q['id']);
      if (!ids.add(questionId)) continue;
      final label = plainText(q['en_question_text']);
      final ar = plainText(q['ar_question_text']);
      final state = switch (q['stage_element_status']) {
        'approved' => TaskReview.approved,
        'underreview' => TaskReview.submitted,
        'unapprove' => TaskReview.rejected,
        'original_required' => TaskReview.original,
        'pending' || 'pending_request' =>
          _yes(q['stage_element_answer'])
              ? TaskReview.submitted
              : TaskReview.pending,
        _ => TaskReview.unknown,
      };
      // A "text" element is a read-only instruction. Only "input" requests text.
      final type = switch (q['type']) {
        'input' => TaskResponseType.input,
        'appointment' => TaskResponseType.appointment,
        _ => null,
      };
      final meeting = switch (q['appointment_type']) {
        'virtual' => TaskMeeting.virtual,
        'physical' => TaskMeeting.physical,
        _ => null,
      };
      final appointment = type == TaskResponseType.appointment;
      final location = appointment && meeting == TaskMeeting.physical
          ? plainText(q['appointment_location'])
          : '';
      final validMeeting =
          meeting == TaskMeeting.virtual ||
          (meeting == TaskMeeting.physical && location.isNotEmpty);
      final unanswered = switch (q['stage_element_answer']) {
        0 || '0' || false => true,
        _ => false,
      };
      tasks.add(
        ApplicationTask(
          stageId: id,
          id: questionId,
          title: label.isEmpty ? ar : label,
          arabicTitle: ar.isEmpty ? label : ar,
          review: state,
          upload: q['type'] == 'uploadfile',
          responseType: unanswered || state == TaskReview.rejected
              ? type
              : null,
          meeting: appointment ? meeting : null,
          location: location,
          slots: appointment && validMeeting ? _slots(q) : const [],
        ),
      );
    }
    final en = plainText(stage['en_page_title']);
    final ar = plainText(stage['ar_page_title']);
    final complete =
        tasks.isNotEmpty && tasks.every((q) => q.review == TaskReview.approved);
    result.add(
      ApplicationStage(
        en.isEmpty ? ar : en,
        ar.isEmpty ? en : ar,
        complete
            ? ApplicationStageState.completed
            : tasks.isEmpty
            ? ApplicationStageState.pending
            : ApplicationStageState.current,
        number: positiveId(stage['stage_no']),
        tasks: List.unmodifiable(tasks),
      ),
    );
  }
  result.sort((a, b) => a.number!.compareTo(b.number!));
  return List.unmodifiable(result);
}
