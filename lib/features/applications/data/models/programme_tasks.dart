import '../../../../core/data/utils/api_fields.dart';
import '../../domain/entities/application.dart';

/// Programme forms have independent question and answer IDs. Only answers for
/// this exact application, stage and question can affect a client action.
ApplicationStage programmeStage(
  ApplicationStage stage,
  Object? body,
  String applicationId,
  String? familyRoot,
) {
  final form = stage.programme!;
  final tasks = [...stage.tasks];
  var complete =
      tasks.isEmpty || stage.state == ApplicationStageState.completed;
  final seen = <int>{};
  if (body != null) {
    final response = row(body);
    if (response['success'] != true) {
      throw const FormatException('Invalid form');
    }
    for (final q in rows(response['data'])) {
      if (q['deleted_at'] != null) continue;
      final id = positiveId(q['id']);
      if (positiveId(q['programms_form_id']) != form.formId || !seen.add(id)) {
        throw const FormatException('Unexpected form question');
      }
      final answers = rows(
        q['answers'],
      ).where((a) => a['deleted_at'] == null).toList();
      if (answers.any(
        (a) =>
            a['application_id'].toString() != applicationId ||
            positiveId(a['whitepage_id']) != form.stageId ||
            positiveId(a['programms_form_question_id']) != id,
      )) {
        throw const FormatException('Unexpected answer');
      }
      final answer = answers.firstOrNull;
      final type = q['question_type'];
      final file = type == 'upload_file';
      final download = type == 'download_file';
      final review = answer == null
          ? (download ? TaskReview.approved : TaskReview.pending)
          : switch (answer['status']) {
              'approved' => TaskReview.approved,
              'pending' || 'under_review' => TaskReview.submitted,
              'unapproved' => TaskReview.rejected,
              'required_original' => TaskReview.original,
              _ => TaskReview.unknown,
            };
      final options = <({String en, String ar})>[];
      if (type == 'select') {
        for (var i = 1; i <= 6; i++) {
          final en = stringField(q['select_option${i}_en']);
          if (en.isNotEmpty) {
            options.add((
              en: en,
              ar: stringField(q['select_option${i}_ar'], en),
            ));
          }
        }
      }
      final responseType = switch (type) {
        'text' || 'input' => TaskResponseType.input,
        'select' when options.isNotEmpty => TaskResponseType.select,
        _ => null,
      };
      final en = plainText(q['question_en']);
      final ar = plainText(q['question_ar']);
      final path = stringField(q['downloadable_file']);
      final attachment = download && safeTaskFile(path) ? path : null;
      final answered = stringField(answer?['answer']).isNotEmpty;
      if (!download &&
          (!answered ||
              (file && review != TaskReview.approved) ||
              review == TaskReview.rejected ||
              review == TaskReview.original ||
              review == TaskReview.unknown)) {
        complete = false;
      }
      tasks.add(
        ApplicationTask(
          stageId: form.stageId,
          id: id,
          formId: form.formId,
          answerId: answer == null ? null : positiveId(answer['id']),
          familyRoot: familyRoot,
          title: en.isEmpty ? ar : en,
          arabicTitle: ar.isEmpty ? en : ar,
          review: review,
          upload: file && (en.isNotEmpty || ar.isNotEmpty),
          responseType: responseType,
          choices: List.unmodifiable(options),
          attachment: attachment,
          webOnly: download
              ? attachment == null
              : !file && responseType == null,
          shipment: stringField(answer?['shipment']),
          tracking: stringField(answer?['tracking_number']?.toString()),
        ),
      );
    }
  }
  return ApplicationStage(
    stage.title,
    stage.arabicTitle,
    seen.isNotEmpty && complete
        ? ApplicationStageState.completed
        : ApplicationStageState.released,
    description: stage.description,
    arabicDescription: stage.arabicDescription,
    number: stage.number,
    programme: form,
    tasks: List.unmodifiable(tasks),
    formUnavailable: seen.isEmpty,
  );
}

bool safeTaskFile(String path) =>
    path.startsWith('files/') &&
    !path.contains(RegExp(r'[\\\x00-\x1F%:?#]')) &&
    !path.split('/').any((part) => part.isEmpty || part == '.' || part == '..');

Map<String, String> programmeFields(
  String applicationId,
  ApplicationTask task,
) => {
  'programms_form_question_id': task.id.toString(),
  'programms_form_id': task.formId!.toString(),
  'application_id': applicationId,
  'whitepage_id': task.stageId.toString(),
};

bool programmeSaved(Object? body, String id, ApplicationTask task) {
  if (body is! ApiRow ||
      body['errors'] != null ||
      body['error'] != null ||
      body['success'] == false) {
    return false;
  }
  final data = body['data'];
  return data is ApiRow &&
      (int.tryParse('${data['id']}') ?? 0) > 0 &&
      data['status'] == 'pending' &&
      programmeFields(
        id,
        task,
      ).entries.every((e) => data[e.key].toString() == e.value);
}
