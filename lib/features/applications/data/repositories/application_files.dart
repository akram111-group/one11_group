import 'dart:typed_data';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/data/utils/file_download.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/utils/files/file_utils.dart';
import '../../../../core/utils/media_picker_utils.dart';
import '../../domain/entities/application.dart';
import '../../domain/repositories/applications_repository.dart';

import '../models/family_member_draft.dart';
import '../models/programme_tasks.dart';

part 'application_operations.dart';

/// Keep a bounded snapshot of the exact bytes selected for review and submission.
class ApplicationFile {
  ApplicationFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
  static const extensions = ['pdf', 'png', 'jpg', 'jpeg'];
  static const limit = FileUtils.maxUploadSizeInBytes;
  static const maxIntakeBytes = 30 * 1024 * 1024;
  static Future<Uint8List> read(
    Stream<List<int>> stream, {
    int maxBytes = limit,
  }) async {
    return readBoundedBytes(stream, maxBytes: maxBytes);
  }

  bool get valid => validFor(limit);
  bool validFor(int maxBytes) {
    if (bytes.isEmpty ||
        bytes.length > maxBytes ||
        name.length > 220 ||
        name.contains(RegExp(r'[\\/:"\x00-\x1F\u202a-\u202e\u2066-\u2069]'))) {
      return false;
    }
    final signature = switch (name.toLowerCase().split('.').last) {
      'pdf' => [37, 80, 68, 70, 45],
      'jpg' || 'jpeg' => [255, 216, 255],
      'png' => [137, 80, 78, 71, 13, 10, 26, 10],
      _ => <int>[],
    };
    return signature.isNotEmpty &&
        bytes.length >= signature.length &&
        signature.asMap().entries.every((e) => bytes[e.key] == e.value);
  }

  MultipartFile multipart({int maxBytes = limit}) {
    if (!validFor(maxBytes)) throw const FormatException('Invalid file');
    final ext = name.toLowerCase().split('.').last;
    return MultipartFile.fromBytes(
      bytes,
      filename: name,
      contentType: DioMediaType.parse(
        ext == 'pdf'
            ? 'application/pdf'
            : ext == 'png'
            ? 'image/png'
            : 'image/jpeg',
      ),
    );
  }
}

@lazySingleton
class ApplicationFilePicker {
  ApplicationFilePicker(this.picker);
  final MediaPickerUtils picker;
  Future<ApplicationFile?> pick({int maxBytes = ApplicationFile.limit}) async {
    final files = await picker.pickFiles(
      extensions: ApplicationFile.extensions,
    );
    if (files.isEmpty) return null;
    final file = files.single;
    if (await file.length() > maxBytes) {
      throw const FormatException();
    }
    final selected = ApplicationFile(
      file.name,
      await ApplicationFile.read(file.readAsByteStream(), maxBytes: maxBytes),
    );
    if (!selected.validFor(maxBytes)) throw const FormatException();
    return selected;
  }

  Future<bool> save(ApplicationFile file) async =>
      await FilePicker.saveFile(fileName: file.name, bytes: file.bytes) != null;
}

@injectable
class ApplicationFiles extends BaseRepositoryImpl {
  ApplicationFiles(this.dio, this.apps, this.auth) : revision = auth.revision;
  final Dio dio;
  final ApplicationsRepository apps;
  final AuthBloc auth;
  final int revision;
  bool _busy = false;
  bool get current =>
      auth.state == AuthStatus.authenticated && revision == auth.revision;
  static const _cancel = ServerFailure(errorCode: ServerErrorCode.cancelled);
  Future<Either<Failure, T>> _checked<T>(
    String id,
    Future<T> Function(ApplicationRecord) action, {
    String? familyRoot,
  }) async {
    if (!current || _busy) return const Left(_cancel);
    _busy = true;
    try {
      final owned = await apps.getApplication(id, familyRoot: familyRoot);
      if (!current) return const Left(_cancel);
      final outcome = await owned.fold<Future<Either<Failure, T>>>(
        (f) async => Left(f),
        (record) => request(() => action(record)),
      );
      return current ? outcome : const Left(_cancel);
    } finally {
      _busy = false;
    }
  }

  Future<Either<Failure, Unit>> upload(
    String id,
    ApplicationFile file, {
    ApplicationDocument? document,
    ApplicationTask? task,
  }) => _checked(id, (record) async {
    final form = FormData();
    final String path;
    if (document != null && task == null) {
      final doc = record.documents
          .where(
            (d) =>
                d.id == document.id &&
                d.canReplace &&
                !d.transfer &&
                d.storagePath == document.storagePath &&
                d.review == document.review,
          )
          .firstOrNull;
      if (doc == null) throw const FormatException('Document changed');
      path = 'applications/change-document-status/${doc.id}';
      form.files.add(MapEntry('document', file.multipart()));
    } else if (task != null && document == null) {
      final found = record.stages
          .expand((s) => s.tasks)
          .any(
            (q) =>
                q.matches(task) &&
                q.title == task.title &&
                q.arabicTitle == task.arabicTitle &&
                q.acceptsFile &&
                q.review == task.review,
          );
      if (!found) throw const FormatException('Upload no longer requested');
      if (task.formId != null) {
        path = 'programms-forms-answers';
        form.fields.addAll(programmeFields(id, task).entries);
        form.files.add(MapEntry('answer', file.multipart()));
      } else {
        path = 'submit-answer/${task.stageId}';
        form.fields.add(
          MapEntry('whitepagequestion_ids[0]', task.id.toString()),
        );
        form.files.add(MapEntry('answer[0][0]', file.multipart()));
      }
    } else {
      throw const FormatException('Missing upload target');
    }
    final response = await dio.post<dynamic>(
      path,
      data: form,
      options: Options(
        extra: {
          AuthInterceptor.requiresAuth: true,
          AuthInterceptor.expectedRevision: revision,
        },
        followRedirects: false,
      ),
    );
    if (task != null && task.formId != null) {
      if (response.statusCode != 201 ||
          !programmeSaved(response.data, id, task)) {
        throw const FormatException('Programme upload unconfirmed');
      }
      return unit;
    }
    final body = row(response.data);
    if (response.statusCode != 200 ||
        body['success'] == false ||
        body['error'] != null ||
        body['errors'] != null ||
        (body['success'] != true && stringField(body['message']).isEmpty)) {
      throw const FormatException('Upload failed');
    }
    if (document != null) {
      final updated = row(body['data']);
      if (positiveId(updated['id']) != document.id ||
          updated['application_id'].toString() != id) {
        throw const FormatException('Unexpected upload response');
      }
    }
    return unit;
  }, familyRoot: document?.familyRoot ?? task?.familyRoot);

  Future<Either<Failure, ApplicationFile>> download(
    String id,
    ApplicationDocument target,
  ) => _checked(id, (record) async {
    final doc = record.documents
        .where(
          (d) =>
              d.id == target.id &&
              d.storagePath != null &&
              d.storagePath == target.storagePath,
        )
        .firstOrNull;
    if (doc == null) throw const FormatException('Document changed');
    return _readDocument(doc.filename, doc.storagePath!);
  }, familyRoot: target.familyRoot);

  Future<ApplicationFile> _readDocument(String name, String path) async {
    final file = ApplicationFile(
      name,
      await _downloadBytes('download-file', query: {'file': path}),
    );
    if (!file.valid) throw const FormatException('Invalid download');
    return file;
  }

  Future<Uint8List> _downloadBytes(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    return downloadFileBytes(
      dio,
      path,
      query: query,
      current: () => current,
      maxBytes: ApplicationFile.limit,
    );
  }
}
