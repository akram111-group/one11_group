import '../../../../core/data/utils/api_fields.dart';
import '../../domain/entities/application.dart';

bool _enabled(Object? value) => value == true || value == 1 || value == '1';

List<ApplicationDocument> applicationDocuments(
  ApiRow item, {
  String? familyRoot,
}) {
  final documents =
      item['application_documents'] ?? item['applicationDocuments'];
  if (documents == null) return const [];
  final seen = <int>{};
  final result = <ApplicationDocument>[];
  for (final doc in rows(documents)) {
    if (doc['deleted_at'] != null ||
        positiveId(doc['application_id']) != positiveId(item['id']) ||
        !seen.add(positiveId(doc['id']))) {
      continue;
    }
    // Keep storage paths, external transfer links and signed URL parameters out of the UI.
    final path = stringField(doc['document']).replaceAll('\\', '/');
    final filename = _enabled(doc['iswetransfer']) || path.contains('://')
        ? ''
        : path
              .split(RegExp(r'[?#]'))
              .first
              .split('/')
              .last
              .replaceAll(RegExp(r'[\x00-\x1F\u202A-\u202E\u2066-\u2069]'), '');
    final status = switch (stringField(doc['status']).toLowerCase()) {
      'approved' => DocumentReview.approved,
      'pending' => DocumentReview.pending,
      'rejected' => DocumentReview.rejected,
      'request original' ||
      'request_original' ||
      'original_required' => DocumentReview.originalRequired,
      _ => DocumentReview.unknown,
    };
    final storage = path.split(RegExp(r'[?#]')).first;
    final safe =
        filename.isNotEmpty &&
        storage.startsWith('files/') &&
        !storage.contains(RegExp(r'[\x00-\x1F%:]')) &&
        !storage.split('/').any((s) => s.isEmpty || s == '.' || s == '..');
    result.add(
      ApplicationDocument(
        filename,
        status,
        plainText(doc['comment']),
        id: positiveId(doc['id']),
        storagePath: safe ? storage : null,
        familyRoot: familyRoot,
        transfer: _enabled(doc['iswetransfer']),
        shipment: stringField(doc['shipment']),
        tracking: stringField(doc['tracking_number']?.toString()),
      ),
    );
  }
  return result;
}

String? _amount(Object? raw) {
  final text = raw?.toString().trim();
  return text != null && RegExp(r'^\d+(?:\.\d+)?$').hasMatch(text)
      ? text
      : null;
}

FeeStatus _feeStatus(ApiRow question) {
  final partial = question['partial_payment_status'];
  if (partial == 'fully_paid' || question['payment_status'] == 'success') {
    return FeeStatus.paid;
  }
  if (partial == 'partialy_paid' || partial == 'partially_paid') {
    return FeeStatus.partial;
  }
  if (question['payment_status'] == 'failed') return FeeStatus.failed;
  return switch (question['stage_element_status']) {
    'pending' || 'pending_request' => FeeStatus.pending,
    'underreview' => FeeStatus.review,
    'unapprove' => FeeStatus.rejected,
    'original_required' => FeeStatus.originalRequired,
    _ => FeeStatus.unknown,
  };
}

List<ApplicationFee> applicationFees(Object? body, int applicationId) {
  if (body == null || body is String && body.trim().isEmpty) return const [];
  final result = <ApplicationFee>[];
  final seen = <int>{};
  // The API can include other members of the same family or other applications.
  for (final stage in rows(row(body)['data'])) {
    if (stage['deleted_at'] != null ||
        !_enabled(stage['is_payment']) ||
        !_enabled(stage['is_submitted_to_client']) ||
        positiveId(stage['application_id']) != applicationId) {
      continue;
    }
    final parent = row(stage['application']);
    if (parent['deleted_at'] != null ||
        positiveId(parent['id']) != applicationId) {
      continue;
    }
    final stageId = positiveId(stage['id']);
    final en = stringField(stage['en_page_title']);
    final ar = stringField(stage['ar_page_title']);
    final date = stringField(stage['due_date']).split(RegExp('[T ]')).first;
    final due = DateTime.tryParse(date);
    for (final q in rows(stage['white_page_questions'])) {
      if (q['deleted_at'] != null ||
          q['type'] != 'payment' ||
          positiveId(q['whitepage_id']) != stageId ||
          !seen.add(positiveId(q['id']))) {
        continue;
      }
      final currency = stringField(q['currency']).toUpperCase();
      result.add(
        ApplicationFee(
          title: en.isEmpty ? ar : en,
          arabicTitle: ar.isEmpty ? en : ar,
          status: _feeStatus(q),
          dueDate: due?.toIso8601String().split('T').first == date ? due : null,
          currency: RegExp(r'^[A-Z]{3}$').hasMatch(currency) ? currency : null,
          price: _amount(q['price']),
          paid: _amount(q['paid_amount']),
          remaining: _amount(q['remaining_balance']),
        ),
      );
    }
  }
  return List.unmodifiable(result);
}
