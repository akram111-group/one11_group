import '../../../../core/data/utils/api_fields.dart';
import '../../domain/entities/application.dart';
import 'programme_tasks.dart';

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

// Keep pages separate until each programme form has been loaded by its own ID.
class ReleasedPages {
  final pages = <ApplicationStage>[];
  final _proposalStages = <int>{};

  List<ApplicationStage> toStages() {
    final groups = <int, List<ApplicationStage>>{};
    for (final page in pages) {
      (groups[page.number!] ??= []).add(page);
    }
    return List.unmodifiable([
      for (final number in groups.keys.toList()..sort())
        _stage(number, groups[number]!),
    ]);
  }

  ApplicationStage _stage(int number, List<ApplicationStage> group) {
    String combine(
      String? Function(ApplicationStage) field,
      String separator,
    ) => group
        .map(field)
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toSet()
        .join(separator);
    final en = combine((s) => s.description, '\n');
    final ar = combine((s) => s.arabicDescription, '\n');
    // A proposal can also gate completion. Its selection rules are unconfirmed.
    final complete =
        !_proposalStages.contains(number) &&
        group.every(
          (s) =>
              s.state == ApplicationStageState.completed && !s.formUnavailable,
        );
    return ApplicationStage(
      combine((s) => s.title, ' · '),
      combine((s) => s.arabicTitle, ' · '),
      complete
          ? ApplicationStageState.completed
          : ApplicationStageState.released,
      number: number,
      description: en.isEmpty ? null : en,
      arabicDescription: ar.isEmpty ? null : ar,
      tasks: List.unmodifiable(group.expand((s) => s.tasks)),
      formUnavailable: group.any((s) => s.formUnavailable),
    );
  }
}

ReleasedPages releasedApplicationPages(
  Object? body,
  int applicationId, {
  String? familyRoot,
}) {
  final data = row(row(body)['data']);
  if (positiveId(data['id']) != applicationId || data['deleted_at'] != null) {
    throw const FormatException('Unexpected task owner');
  }
  final result = ReleasedPages();
  final seen = <int>{};
  for (final stage in rows(data['whitepages'])) {
    if (stage['deleted_at'] != null ||
        !_yes(stage['is_submitted_to_client']) ||
        _yes(stage['is_payment']) ||
        _yes(stage['is_invoice']) ||
        positiveId(stage['application_id']) != applicationId) {
      continue;
    }
    if (_yes(stage['is_proposal'])) {
      final number = int.tryParse('${stage['stage_no']}');
      if (number != null) result._proposalStages.add(number);
      continue;
    }
    final id = positiveId(stage['id']);
    if (!seen.add(id)) continue;
    final tasks = <ApplicationTask>[];
    // Web counts an answer for ordinary fields. Files require staff approval too.
    var allComplete = true;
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
      final fileTask = const {'uploadfile', 'form', 'OCR'}.contains(q['type']);
      final answered = _yes(q['stage_element_answer']);
      if (!answered ||
          (fileTask && state != TaskReview.approved) ||
          state == TaskReview.rejected ||
          state == TaskReview.original) {
        allComplete = false;
      }
      final choices = <({String en, String ar})>[];
      if (q['type'] == 'select') {
        for (var i = 1; i <= 6; i++) {
          final en = stringField(q['en_option$i']);
          final ar = stringField(q['ar_option$i']);
          if (en.isNotEmpty || ar.isNotEmpty) {
            choices.add((en: en.isEmpty ? ar : en, ar: ar.isEmpty ? en : ar));
          }
        }
      }
      final attachment = stringField(q['download_file']);

      final type = switch (q['type']) {
        'input' => TaskResponseType.input,
        'select' when choices.isNotEmpty => TaskResponseType.select,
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
          familyRoot: familyRoot,
          webOnly:
              (q['type'] == 'OCR' && state != TaskReview.approved) ||
              (q['type'] == 'downloadfile' && !safeTaskFile(attachment)) ||
              (q['type'] == 'form' &&
                  stringField(q['wetransfer']).isNotEmpty &&
                  state != TaskReview.approved),
          upload:
              q['type'] == 'uploadfile' ||
              (q['type'] == 'form' && stringField(q['wetransfer']).isEmpty),
          choices: List.unmodifiable(choices),
          attachment:
              const {'form', 'downloadfile'}.contains(q['type']) &&
                  safeTaskFile(attachment)
              ? attachment
              : null,
          comment: plainText(q['comment']),
          shipment: stringField(q['shipment']),
          tracking: stringField(q['tracking_number']?.toString()),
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
    final complete = tasks.isNotEmpty && allComplete;
    final description = plainText(stage['en_extra_information']);
    final arabicDescription = plainText(stage['ar_extra_information']);
    result.pages.add(
      ApplicationStage(
        en.isEmpty ? ar : en,
        ar.isEmpty ? en : ar,
        complete
            ? ApplicationStageState.completed
            : ApplicationStageState.released,
        description: description.isEmpty ? arabicDescription : description,
        arabicDescription: arabicDescription.isEmpty
            ? description
            : arabicDescription,
        number: positiveId(stage['stage_no']),
        programme: stage['programms_form_id'] == null
            ? null
            : (stageId: id, formId: positiveId(stage['programms_form_id'])),
        tasks: List.unmodifiable(tasks),
      ),
    );
  }
  return result;
}
