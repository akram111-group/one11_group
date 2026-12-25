import 'dart:typed_data';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/utils/files/file_utils.dart';
import '../../../../core/utils/media_picker_utils.dart';
import '../../domain/entities/application.dart';
import '../../domain/repositories/applications_repository.dart';

/// Keep a bounded snapshot of the exact bytes selected for review and submission.
class ApplicationFile {
  ApplicationFile(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
  static const extensions = ['pdf', 'png', 'jpg', 'jpeg'];
  static const limit = FileUtils.maxUploadSizeInBytes;
  static Future<Uint8List> read(Stream<List<int>> stream) async {
    final builder = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      if (builder.length + chunk.length > limit) {
        throw const FormatException('File too large');
      }
      builder.add(chunk);
    }
    return builder.takeBytes();
  }

  bool get valid {
    if (bytes.isEmpty ||
        bytes.length > limit ||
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

  MultipartFile multipart() {
    if (!valid) throw const FormatException('Invalid file');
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
  Future<ApplicationFile?> pick() async {
    final files = await picker.pickFiles(
      extensions: ApplicationFile.extensions,
    );
    if (files.isEmpty) return null;
    final file = files.single;
    if (await file.length() > ApplicationFile.limit) {
      throw const FormatException();
    }
    final selected = ApplicationFile(
      file.name,
      await ApplicationFile.read(file.readAsByteStream()),
    );
    if (!selected.valid) throw const FormatException();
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
  final AuthCubit auth;
  final int revision;
  bool _busy = false;
  bool get current =>
      auth.state == AuthStatus.authenticated && revision == auth.revision;
  static const _cancel = ServerFailure(errorCode: ServerErrorCode.cancelled);
  Future<Either<Failure, T>> _checked<T>(
    String id,
    Future<T> Function(ApplicationRecord) action,
  ) async {
    if (!current || _busy) return const Left(_cancel);
    _busy = true;
    try {
      final owned = await apps.getApplication(id);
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
                q.stageId == task.stageId &&
                q.id == task.id &&
                q.acceptsFile &&
                q.review == task.review,
          );
      if (!found) throw const FormatException('Upload no longer requested');
      path = 'submit-answer/${task.stageId}';
      form.fields.add(MapEntry('whitepagequestion_ids[0]', task.id.toString()));
      form.files.add(MapEntry('answer[0][0]', file.multipart()));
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
  });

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
    // The download endpoint is public. Never include bearer credentials,
    // even when the server redirects to a temporary storage URL.
    Options options() => Options(
      responseType: ResponseType.stream,
      followRedirects: false,
      extra: {AuthInterceptor.skipAuth: true},
      validateStatus: (s) => s == 200 || s == 302,
    );
    var response = await dio.get<ResponseBody>(
      'download-file',
      queryParameters: {'file': doc.storagePath},
      options: options(),
    );
    if (response.statusCode == 302) {
      await response.data?.stream.listen(null).cancel();
      final url = Uri.tryParse(response.headers.value('location') ?? '');
      if (!current ||
          url == null ||
          url.scheme != 'https' ||
          url.userInfo.isNotEmpty ||
          url.port != 443 ||
          !url.host.endsWith('.amazonaws.com') ||
          !url.queryParameters.containsKey('X-Amz-Signature')) {
        throw const FormatException('Invalid redirect');
      }
      response = await dio.getUri<ResponseBody>(url, options: options());
    }
    if (response.statusCode != 200 || response.data == null) {
      throw const FormatException();
    }
    final file = ApplicationFile(
      doc.filename,
      await ApplicationFile.read(response.data!.stream),
    );
    if (!file.valid) throw const FormatException('Invalid download');
    return file;
  });
}
