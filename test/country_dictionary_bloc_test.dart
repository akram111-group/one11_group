import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'package:one11_group/features/services/domain/entities/service_detail.dart';
import 'package:one11_group/features/services/domain/repositories/service_detail_repository.dart';
import 'package:one11_group/features/services/presentation/blocs/country_dictionary/country_dictionary_bloc.dart';

class _Config implements Configuration {
  const _Config(this.baseUrl);
  @override
  final String baseUrl;
}

class _Dictionary extends Fake implements ServiceDetailRepository {
  bool offline = false;
  int calls = 0;
  @override
  Future<Either<Failure, List<DictionaryCountry>>> getDictionary() async {
    calls++;
    if (offline) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.noInternetConnection),
      );
    }
    return const Right([
      DictionaryCountry(
        id: 1,
        name: DictionaryText('Angola', 'أنغولا'),
        acquisition: DictionaryText('Acquisition', 'الاكتساب'),
        loss: DictionaryText('Loss', 'الفقدان'),
        sources: 'Public source',
      ),
    ]);
  }
}

void main() {
  const dev = _Config('https://dev.example.invalid/api/');
  const staging = _Config('https://stg.example.invalid/api/');
  setUp(() => HydratedBloc.storage = MemoryBlocStorage());
  tearDown(() async {
    await HydratedBloc.storage.close();
    HydratedBloc.storage = null;
  });

  test(
    'restores public bilingual data and revalidates without replacing it on a failed refresh',
    () async {
      final repo = _Dictionary();
      final first = CountryDictionaryBloc(
        serviceDetailRepository: repo,
        configuration: dev,
      );
      final loaded = first.stream.firstWhere(
        (s) => s is CountryDictionarySuccessful,
      );
      first.add(const CountryDictionaryRequested());
      await loaded;
      await first.close();
      repo.offline = true;
      final restored = CountryDictionaryBloc(
        serviceDetailRepository: repo,
        configuration: dev,
      );
      addTearDown(restored.close);
      expect(restored.state.data!.single.name.arabic, 'أنغولا');
      expect(restored.state.data!.single.sources, 'Public source');
      restored.add(const CountryDictionaryRequested());
      await Future<void>.delayed(Duration.zero);
      expect(repo.calls, 2);
      expect(restored.state, isA<CountryDictionarySuccessful>());
      expect(restored.state.data!.single.name.english, 'Angola');

      final other = CountryDictionaryBloc(
        serviceDetailRepository: repo,
        configuration: staging,
      );
      addTearDown(other.close);
      expect(other.state.data, isNull);
      final failed = other.stream.firstWhere(
        (s) => s is CountryDictionaryFailure,
      );
      other.add(const CountryDictionaryRequested());
      await failed;
      expect(other.toJson(other.state), isNull);
    },
  );

  test(
    'malformed or partial rows are discarded before the screen can display them',
    () async {
      final bloc = CountryDictionaryBloc(
        serviceDetailRepository: _Dictionary(),
        configuration: dev,
      );
      addTearDown(bloc.close);
      expect(
        bloc.fromJson({
          'countries': [
            {'id': 1},
          ],
        }),
        isNull,
      );
      expect(bloc.fromJson({'countries': []}), isNull);
      expect(bloc.toJson(const CountryDictionaryLoading()), isNull);
    },
  );
}
