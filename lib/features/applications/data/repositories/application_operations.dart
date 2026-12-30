part of 'application_files.dart';

enum ApplicationExport { pdf, xlsx }

class DeliveryTarget {
  const DeliveryTarget.document(ApplicationDocument value)
    : document = value,
      task = null;
  const DeliveryTarget.task(ApplicationTask value)
    : task = value,
      document = null;
  final ApplicationDocument? document;
  final ApplicationTask? task;
  String? get root => document?.familyRoot ?? task?.familyRoot;
  String get courier => document?.shipment ?? task!.shipment;
  String get tracking => document?.tracking ?? task!.tracking;
  bool get requested =>
      document?.review == DocumentReview.originalRequired ||
      task?.review == TaskReview.original;
  bool get canSubmit => requested && courier.isEmpty && tracking.isEmpty;
  bool get canTrack =>
      courier.isNotEmpty &&
      courier.length <= 50 &&
      RegExp(r'^[a-zA-Z0-9 -]{1,255}$').hasMatch(tracking);

  DeliveryTarget _refresh(ApplicationRecord record) {
    final doc = document;
    if (doc != null && doc.id != null) {
      final match = record.documents.where((d) => d.id == doc.id).singleOrNull;
      if (match != null) return DeliveryTarget.document(match);
    } else if (task != null) {
      return DeliveryTarget.task(_findTask(record, task!));
    }
    throw const FormatException('Missing shipment target');
  }
}

ApplicationTask _findTask(ApplicationRecord record, ApplicationTask task) {
  final found = record.stages
      .expand((s) => s.tasks)
      .where((t) => t.matches(task))
      .singleOrNull;
  if (found == null) throw const FormatException('Task changed');
  return found;
}

extension ApplicationOperations on ApplicationFiles {
  Options get _client => Options(
    followRedirects: false,
    extra: {
      AuthInterceptor.requiresAuth: true,
      AuthInterceptor.expectedRevision: revision,
    },
  );

  ApiRow _success(Response<dynamic> response) {
    final body = row(response.data);
    if (response.statusCode != 200 ||
        body['success'] == false ||
        body['error'] != null ||
        body['errors'] != null) {
      throw const FormatException('Unexpected application response');
    }
    return body;
  }

  Future<Either<Failure, Unit>> requestDeletion(String id) =>
      _checked(id, (item) async {
        if (item.deletionPending || item.familyRoot != null) {
          throw const FormatException('Request unavailable');
        }
        final body = _success(
          await dio.post<dynamic>(
            'applications-deletion-requests/$id/request-deletion',
            options: _client,
          ),
        );
        final data = row(body['data']);
        if (data['id'].toString() != id ||
            stringField(data['request_deletion_at']).isEmpty) {
          throw const FormatException('Deletion request unconfirmed');
        }
        return unit;
      });

  Future<Either<Failure, ApplicationFile>> exportReport(
    String id,
    ApplicationExport format,
  ) => _checked(id, (item) async {
    final response = await dio.post<dynamic>(
      'applications/$id/export',
      data: {'format': format.name},
      options: _client,
    );
    final data = row(_success(response)['data']);
    final link = Uri.tryParse(stringField(data['download_url']));
    // Keep the signed query intact and pin the download to the API origin.
    if (!current ||
        data['count'] != 1 ||
        link == null ||
        link.hasFragment ||
        link.path != '/api/export/file/download' ||
        ((link.hasScheme || link.hasAuthority) &&
            (!link.isAbsolute ||
                link.origin != response.requestOptions.uri.origin ||
                link.userInfo.isNotEmpty))) {
      throw const FormatException('Invalid report link');
    }
    final query = link.queryParameters;
    final path = query['file'] ?? '';
    if (link.queryParametersAll.values.any((v) => v.length != 1) ||
        (query['signature'] ?? '').isEmpty ||
        int.tryParse(query['expires'] ?? '') == null ||
        !path.startsWith('exports/applications/') ||
        path.contains('..') ||
        path.contains(RegExp(r'[%:\\]'))) {
      throw const FormatException('Invalid report path');
    }
    final bytes = await _downloadBytes('export/file/download?${link.query}');
    final magic = format == ApplicationExport.pdf
        ? [37, 80, 68, 70, 45]
        : [80, 75, 3, 4];
    if (bytes.length < magic.length ||
        magic.asMap().entries.any((e) => bytes[e.key] != e.value)) {
      throw const FormatException('Unexpected report format');
    }
    return ApplicationFile('application-$id.${format.name}', bytes);
  });

  Future<Either<Failure, ApplicationFile>> attachment(
    String id,
    ApplicationTask task,
  ) => _checked(id, (item) async {
    final path = _findTask(item, task).attachment;
    if (path == null || path != task.attachment) {
      throw const FormatException('Attachment changed');
    }
    return _readDocument(path.split('/').last, path);
  }, familyRoot: task.familyRoot);

  Future<void> _updateDocument(
    String id,
    int document,
    Map<String, String> fields,
  ) async {
    final result = await dio.post<dynamic>(
      'applications/change-document-status/$document',
      data: FormData.fromMap(fields),
      options: _client,
    );
    final data = row(_success(result)['data']);
    if (positiveId(data['id']) != document ||
        data['application_id'].toString() != id) {
      throw const FormatException('Document mismatch');
    }
  }

  Future<Either<Failure, Unit>> replaceLink(
    String id,
    ApplicationDocument doc,
    String link,
  ) => _checked(id, (item) async {
    final fresh = item.documents.where((d) => d.id == doc.id).singleOrNull;
    if (fresh == null ||
        !fresh.transfer ||
        fresh.id == null ||
        fresh.review != DocumentReview.rejected ||
        !FamilyMemberDraft.validLink(link) ||
        link.length > 2048) {
      throw const FormatException('Replacement unavailable');
    }
    await _updateDocument(id, fresh.id!, {'document': link});
    return unit;
  }, familyRoot: doc.familyRoot);

  Future<Either<Failure, Unit>> submitDelivery(
    String id,
    DeliveryTarget target, {
    required String courier,
    String tracking = '',
    String documentType = '',
  }) => _checked(id, (item) async {
    final fresh = target._refresh(item);
    if (!fresh.canSubmit ||
        courier.trim().isEmpty ||
        courier.length > 150 ||
        tracking.length > 255 ||
        documentType.length > 255) {
      throw const FormatException('Invalid delivery');
    }
    final fields = {
      'shipment': courier.trim(),
      if (tracking.isNotEmpty) 'tracking_number': tracking,
      if (documentType.isNotEmpty) 'document_type': documentType,
    };
    if (fresh.document != null) {
      await _updateDocument(id, fresh.document!.id!, fields);
    } else {
      final task = fresh.task!;
      final programme = task.formId != null;
      if (programme && task.answerId == null) {
        throw const FormatException('Missing original answer');
      }
      final response = await dio.put<dynamic>(
        programme ? 'applications/submit-shipment' : 'submit-shipment',
        options: _client,
        data: {
          if (programme)
            'programms_form_answer_ids': [task.answerId!]
          else
            'whitepagequestion_ids': [task.id],
          for (final field in fields.entries) field.key: [field.value],
        },
      );
      if (stringField(_success(response)['message']).isEmpty) {
        throw const FormatException('Delivery unconfirmed');
      }
    }
    return unit;
  }, familyRoot: target.root);

  Future<Either<Failure, String>> trackDelivery(
    String id,
    DeliveryTarget target,
  ) => _checked(id, (item) async {
    final fresh = target._refresh(item);
    if (!fresh.canTrack ||
        fresh.courier != target.courier ||
        fresh.tracking != target.tracking) {
      throw const FormatException('Shipment changed');
    }
    final result = await dio.get<dynamic>(
      'courier-shipments/tracking',
      options: _client,
      queryParameters: {
        'courier': fresh.courier,
        'tracking_number': fresh.tracking,
      },
    );
    final data = row(_success(result)['data']);
    if (data['supported'] != true ||
        data['tracking_number']?.toString() != fresh.tracking) {
      return '';
    }
    return plainText(data['status']);
  }, familyRoot: target.root);
}
