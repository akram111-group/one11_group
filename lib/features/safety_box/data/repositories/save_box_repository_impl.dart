import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/file_download.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../account/domain/entities/safety_box_pin.dart';
import '../../domain/entities/save_box_file.dart';
import '../../domain/repositories/save_box_repository.dart';
import '../datasources/save_box_remote_datasource.dart';

@Injectable(as: SaveBoxRepository)
class SaveBoxRepositoryImpl extends BaseRepositoryImpl
    implements SaveBoxRepository {
  SaveBoxRepositoryImpl(this.remote, this.auth, this.dio);
  final SaveBoxRemoteDataSource remote;
  final AuthBloc auth;
  final Dio dio;
  int? _unlockedRevision;
  int _lockVersion = 0;
  Map<int, SaveBoxFile> _known = {};
  Map<String, dynamic> get _session => {
    AuthInterceptor.expectedRevision: auth.revision,
  };

  static const maxBytes = SaveBoxFile.limit;
  bool get _unlocked =>
      auth.state == AuthStatus.authenticated &&
      auth.revision == _unlockedRevision;
  Future<Either<Failure, T>> _scoped<T>(Future<T> Function() body) async {
    final revision = auth.revision;
    final result = await request(body);
    if (revision != auth.revision) {
      lock();
      return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
    }
    return result.leftMap(
      (failure) => failure is ServerFailure && (failure.statusCode ?? 0) >= 500
          ? ServerFailure(
              errorCode: failure.errorCode,
              statusCode: failure.statusCode,
            )
          : failure,
    );
  }

  List<SaveBoxFile> _files(Object? body, {required bool wrapped}) {
    final value = wrapped && body is Map ? body['files'] : body;
    if (value is! List || (wrapped && body is Map && body['error'] != null)) {
      throw const FormatException('Invalid Save Box response');
    }
    final files = List<SaveBoxFile>.unmodifiable(
      value.map(SaveBoxFile.fromJson),
    );
    if (files.map((file) => file.id).toSet().length != files.length ||
        files.map((file) => file.owner).whereType<int>().toSet().length > 1) {
      throw const FormatException('Ambiguous file list');
    }
    return files;
  }

  @override
  Future<Either<Failure, List<SaveBoxFile>>> open(SafetyBoxPin pin) async {
    lock();
    final version = _lockVersion;
    final responseResult = await _scoped(() async {
      final response = await remote.open({'pin': pin.value}, _session);
      if (response.response.statusCode != 200) {
        throw const FormatException('Invalid status');
      }
      return _files(response.data, wrapped: false);
    });
    final result = responseResult.leftMap(
      (failure) => failure is ServerFailure && failure.statusCode == 403
          ? ServerFailure(
              errorCode: ServerErrorCode.invalidData,
              statusCode: 403,
              message: failure.message,
            )
          : failure,
    );
    if (version != _lockVersion) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
    }
    result.fold((_) {}, (files) {
      _unlockedRevision = auth.revision;
      _known = {for (final file in files) file.id: file};
    });
    return result;
  }

  @override
  Future<Either<Failure, List<SaveBoxFile>>> upload(PlatformFile file) =>
      _scoped(() async {
        if (!_unlocked) {
          throw const FormatException('PIN verification required');
        }
        final version = _lockVersion;
        final int length;
        try {
          length = await file.length();
        } on Exception {
          throw const FormatException('Selected file is unreadable');
        }
        if (length <= 0 || length >= maxBytes) {
          throw const FormatException('Invalid file size');
        }
        if (!_unlocked || version != _lockVersion) {
          throw const FormatException('Session changed');
        }
        final response = await remote.upload(
          FormData.fromMap({
            'file': MultipartFile.fromStream(
              file.readAsByteStream,
              length,
              filename: file.name,
            ),
          }),
          _session,
        );
        if (!_unlocked ||
            version != _lockVersion ||
            response.response.statusCode != 200) {
          throw const FormatException('Invalid session or response');
        }
        final files = _files(response.data, wrapped: true);
        _known = {for (final file in files) file.id: file};
        return files;
      });
  @override
  Future<Either<Failure, List<SaveBoxFile>>> delete(int id) =>
      _scoped(() async {
        if (!_unlocked || !_known.containsKey(id)) {
          throw const FormatException('File not in unlocked list');
        }
        final version = _lockVersion;
        final response = await remote.delete({'id': id}, _session);
        if (!_unlocked ||
            version != _lockVersion ||
            response.response.statusCode != 200) {
          throw const FormatException('Invalid session or response');
        }
        final files = _files(response.data, wrapped: true);
        _known = {for (final file in files) file.id: file};
        return files;
      });
  @override
  Future<Either<Failure, Unit>> requestPinReset() => _scoped(() async {
    final response = await remote.requestPinReset(_session);
    final body = response.data;
    if (response.response.statusCode != 200 ||
        body is! Map ||
        body['message'] is! String ||
        (body['message'] as String).isEmpty ||
        body['data'] != null ||
        body['error'] != null) {
      throw const FormatException('Invalid PIN reset response');
    }
    return unit;
  });
  @override
  Future<Either<Failure, Uint8List>> download(int id) => _scoped(() async {
    final version = _lockVersion;
    final file = _known[id];
    bool current() =>
        _unlocked && version == _lockVersion && identical(file, _known[id]);
    if (!current() || file == null || !file.downloadable) {
      throw const FormatException('Invalid vault file');
    }
    final bytes = await downloadFileBytes(
      dio,
      'download-file',
      query: {'file': file.path},
      current: current,
      maxBytes: maxBytes - 1,
    );
    if (!current() || bytes.isEmpty) {
      throw const FormatException('Invalid file');
    }
    return bytes;
  });

  @override
  void lock() {
    ++_lockVersion;
    _known = {};
    _unlockedRevision = null;
  }
}
