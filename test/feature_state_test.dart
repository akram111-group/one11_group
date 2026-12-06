import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/base_pagination_response.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/domain/entities/paginated_result.dart';
import 'package:one11_group/core/presentation/blocs/pagination/pagination_cubit.dart';
import 'package:one11_group/core/presentation/blocs/request/request_cubit.dart';
import 'package:one11_group/core/utils/files/file_utils.dart';
import 'package:one11_group/core/utils/forms/validators/max_platform_file_size_validator.dart';
import 'package:reactive_forms/reactive_forms.dart';

final class _LargeFile extends PlatformFile {
  @override
  String get name => 'too-large.pdf';
  @override
  Uri get uri => Uri.parse('memory:too-large.pdf');
  @override
  XFile get xFile => throw UnsupportedError('Not used by this test');
  @override
  int lengthSync() => FileUtils.maxUploadSizeInBytes + 1;
  @override
  Future<int> length() async => lengthSync();
  @override
  Future<Uint8List> readAsBytes() async =>
      throw StateError('Oversized content must not be read');
  @override
  Stream<Uint8List> readAsByteStream() =>
      throw StateError('Oversized content must not be read');
}

void main() {
  test(
    'request state ignores results from older overlapping requests',
    () async {
      final cubit = RequestCubit<String>();
      addTearDown(cubit.close);
      final first = Completer<Either<Failure, String>>();
      final pending = cubit.run(() => first.future);
      await cubit.run(() async => const Right('latest'));
      first.complete(const Right('stale'));
      await pending;
      expect(cubit.state.data, 'latest');
    },
  );

  test('closing a screen while a request is pending is safe', () async {
    final cubit = RequestCubit<String>();
    final response = Completer<Either<Failure, String>>();
    final pending = cubit.run(() => response.future);
    await cubit.close();
    response.complete(const Right('done'));
    await pending;
  });

  test(
    'pagination blocks duplicate loads and stops at the last page',
    () async {
      final requests = <int>[];
      final response = Completer<Either<Failure, PaginatedResult<String>>>();
      final cubit = PaginationCubit<String>((page) {
        requests.add(page);
        return response.future;
      });
      addTearDown(cubit.close);
      final pending = cubit.loadMore();
      await cubit.loadMore();
      response.complete(
        Right(PaginatedResult(items: ['item'], nextPage: null)),
      );
      await pending;
      await cubit.loadMore();
      expect(requests, [1]);
      expect(cubit.state.items, ['item']);
      expect(() => cubit.state.items.add('bad'), throwsUnsupportedError);
    },
  );

  test('refresh ignores an old next-page response', () async {
    final pendingPage = Completer<Either<Failure, PaginatedResult<String>>>();
    var call = 0;
    final cubit = PaginationCubit<String>((page) async {
      ++call;
      if (call == 1) {
        return Right(PaginatedResult(items: ['original'], nextPage: 2));
      }
      if (call == 2) return pendingPage.future;
      return Right(PaginatedResult(items: ['refreshed'], nextPage: null));
    });
    addTearDown(cubit.close);
    await cubit.refresh();
    final pending = cubit.loadMore();
    await cubit.refresh();
    pendingPage.complete(
      Right(PaginatedResult(items: ['stale'], nextPage: null)),
    );
    await pending;
    expect(cubit.state.items, ['refreshed']);
  });

  test('generic pagination parses snake_case metadata and item factories', () {
    final response = BasePaginationResponse<String>.fromJson({
      'data': [
        {'name': 'one'},
      ],
      'pagination': {'page': 1, 'limit': 20, 'total': 21, 'total_pages': 2},
    }, (json) => (json as Map<String, dynamic>)['name'] as String);
    expect(response.data, ['one']);
    expect(response.pagination.canLoadMore, isTrue);
  });

  test(
    'file limits are enforced by both forms and multipart conversion',
    () async {
      final file = _LargeFile();
      final control = FormControl<PlatformFile>(
        value: file,
        validators: [const MaxPlatformFileSizeValidator()],
      );
      addTearDown(control.dispose);
      expect(
        control.hasError(MaxPlatformFileSizeValidator.validationKey),
        isTrue,
      );
      await expectLater(FileUtils.toMultipart(file), throwsFormatException);
    },
  );
  test(
    'failed refresh preserves the existing list and next-page cursor',
    () async {
      var shouldFail = false;
      final pages = <int>[];
      final cubit = PaginationCubit<String>((page) async {
        pages.add(page);
        return shouldFail
            ? const Left(ServerFailure(errorCode: ServerErrorCode.timeout))
            : Right(PaginatedResult(items: ['existing'], nextPage: 2));
      });
      addTearDown(cubit.close);
      await cubit.refresh();
      shouldFail = true;
      await cubit.refresh();
      expect(cubit.state.items, ['existing']);
      expect(cubit.state.nextPage, 2);
      expect(cubit.state.loading, isFalse);
      expect(cubit.state.failure, isA<ServerFailure>());
      shouldFail = false;
      await cubit.retry();
      expect(pages, [1, 1, 1]);
      expect(cubit.state.items, ['existing']);
      expect(cubit.state.failure, isNull);
    },
  );
}
