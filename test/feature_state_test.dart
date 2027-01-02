import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/features/real_estate/domain/repositories/real_estate_repository.dart';
import 'package:one11_group/features/real_estate/presentation/blocs/property_listing/property_listing_bloc.dart';
import 'package:one11_group/features/real_estate/domain/entities/property.dart';
import 'package:one11_group/core/data/models/base_pagination_response.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/domain/entities/paginated_result.dart';
import 'package:one11_group/core/presentation/blocs/pagination/pagination_bloc.dart';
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

class _Listings extends Fake implements RealEstateRepository {
  final first = Completer<Either<Failure, PropertyCatalogue>>();
  @override
  Future<Either<Failure, PropertyCatalogue>> getProperties(String countryId) =>
      countryId == 'gr'
      ? first.future
      : Future.value(const Left(CacheFailure()));
}

void main() {
  test('a late property response cannot replace the latest result', () async {
    final repository = _Listings();
    final bloc = PropertyListingBloc(realEstateRepository: repository);
    addTearDown(bloc.close);
    bloc.add(const PropertyListingFetchRequested(countryId: 'gr'));
    bloc.add(const PropertyListingFetchRequested(countryId: 'ae'));
    await pumpEventQueue();
    repository.first.complete(
      const Left(ServerFailure(errorCode: ServerErrorCode.notFound)),
    );
    await pumpEventQueue();
    expect(bloc.state.failure, isA<CacheFailure>());
  });
  test('closing a screen while a request is pending is safe', () async {
    final repository = _Listings();
    final bloc = PropertyListingBloc(realEstateRepository: repository);
    final loading = bloc.stream.first;
    bloc.add(const PropertyListingFetchRequested(countryId: 'gr'));
    await loading;
    await bloc.close();
    repository.first.complete(const Left(CacheFailure()));
    await pumpEventQueue();
    expect(bloc.state, isA<PropertyListingLoading>());
  });

  test(
    'pagination blocks duplicate loads and stops at the last page',
    () async {
      final requests = <int>[];
      final response = Completer<Either<Failure, PaginatedResult<String>>>();
      final bloc = PaginationBloc<String>(
        loadPage: (page) {
          requests.add(page);
          return response.future;
        },
      );
      addTearDown(bloc.close);
      bloc.add(PaginationNextPageRequested());
      bloc.add(PaginationNextPageRequested());
      await pumpEventQueue();
      response.complete(
        Right(PaginatedResult(items: ['item'], nextPage: null)),
      );
      await pumpEventQueue();
      bloc.add(PaginationNextPageRequested());
      await pumpEventQueue();
      expect(requests, [1]);
      expect(bloc.state.items, ['item']);
      expect(() => bloc.state.items.add('bad'), throwsUnsupportedError);
    },
  );

  test('refresh ignores an old next-page response', () async {
    final pendingPage = Completer<Either<Failure, PaginatedResult<String>>>();
    var call = 0;
    final bloc = PaginationBloc<String>(
      loadPage: (page) async {
        ++call;
        if (call == 1) {
          return Right(PaginatedResult(items: ['original'], nextPage: 2));
        }
        if (call == 2) return pendingPage.future;
        return Right(PaginatedResult(items: ['refreshed'], nextPage: null));
      },
    );
    addTearDown(bloc.close);
    bloc.add(PaginationRefreshRequested());
    await pumpEventQueue();
    bloc.add(PaginationNextPageRequested());
    bloc.add(PaginationRefreshRequested());
    await pumpEventQueue();
    pendingPage.complete(
      Right(PaginatedResult(items: ['stale'], nextPage: null)),
    );
    await pumpEventQueue();
    expect(bloc.state.items, ['refreshed']);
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
      final bloc = PaginationBloc<String>(
        loadPage: (page) async {
          pages.add(page);
          return shouldFail
              ? const Left(ServerFailure(errorCode: ServerErrorCode.timeout))
              : Right(PaginatedResult(items: ['existing'], nextPage: 2));
        },
      );
      addTearDown(bloc.close);
      bloc.add(PaginationRefreshRequested());
      await pumpEventQueue();
      shouldFail = true;
      bloc.add(PaginationRefreshRequested());
      await pumpEventQueue();
      expect(bloc.state.items, ['existing']);
      expect(bloc.state.nextPage, 2);
      expect(bloc.state.loading, isFalse);
      expect(bloc.state.failure, isA<ServerFailure>());
      shouldFail = false;
      bloc.add(PaginationRetryRequested());
      await pumpEventQueue();
      expect(pages, [1, 1, 1]);
      expect(bloc.state.items, ['existing']);
      expect(bloc.state.failure, isNull);
    },
  );
}
