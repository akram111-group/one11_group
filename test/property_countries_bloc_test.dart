import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/bloc_storage.dart';
import 'package:one11_group/features/real_estate/domain/entities/property.dart';
import 'package:one11_group/features/real_estate/domain/repositories/real_estate_repository.dart';
import 'package:one11_group/features/real_estate/presentation/blocs/property_countries/property_countries_bloc.dart';

class _Config implements Configuration {
  const _Config(this.baseUrl);
  @override
  final String baseUrl;
}

class _Repository extends Fake implements RealEstateRepository {
  Either<Failure, List<PropertyCountry>> result = Right([
    PropertyCountry(
      id: 'AE',
      name: const PropertyText('United Arab Emirates', 'الإمارات'),
      flag: '🇦🇪',
      image: Uri.parse('https://example.invalid/photo.jpg?token=private'),
      propertyCount: 8,
      minimum: 0,
      currency: '',
      programme: const PropertyText('', ''),
      searchTerms: const ['Dubai', 'دبي'],
    ),
  ]);

  @override
  Future<Either<Failure, List<PropertyCountry>>> getCountries() async => result;
}

void main() {
  const dev = _Config('https://dev.example.invalid/api/');
  const staging = _Config('https://staging.example.invalid/api/');
  late _Repository repository;

  setUp(() {
    repository = _Repository();
    HydratedBloc.storage = MemoryBlocStorage();
  });
  tearDown(() async {
    await HydratedBloc.storage.close();
    HydratedBloc.storage = null;
  });

  PropertyCountriesBloc open([Configuration config = dev]) {
    final bloc = PropertyCountriesBloc(
      realEstateRepository: repository,
      configuration: config,
    );
    addTearDown(bloc.close);
    return bloc;
  }

  Future<PropertyCountriesState> refresh(PropertyCountriesBloc bloc) {
    final loaded = bloc.stream.firstWhere(
      (s) => s is! PropertyCountriesLoading,
    );
    bloc.add(const PropertyCountriesFetchRequested());
    return loaded;
  }

  test(
    'restores public search data offline and isolates environments',
    () async {
      final first = open();
      await refresh(first);
      expect(first.toJson(first.state).toString(), isNot(contains('private')));
      await first.close();
      expect(open(staging).state, isA<PropertyCountriesInitial>());
      final restored = open();
      expect(restored.state.data!.single.name.arabic, 'الإمارات');
      expect(restored.state.data!.single.matches('دبي'), isTrue);
      repository.result = const Left(
        ServerFailure(errorCode: ServerErrorCode.noInternetConnection),
      );
      final offline = await refresh(restored);
      expect(offline, isA<PropertyCountriesFailure>());
      expect(offline.data!.single.id, 'AE');
      expect(offline.data!.single.image, Uri());
      expect(open().state.data!.single.propertyCount, 8);
    },
  );

  test(
    'authoritative empty list replaces the last successful snapshot',
    () async {
      final first = open();
      await refresh(first);
      repository.result = const Right([]);
      expect(await refresh(first), isA<PropertyCountriesEmpty>());
      expect(open().state.data, isNull);
    },
  );

  test('restores only the current API public property photo links', () async {
    final bloc = open();
    final country = (await refresh(bloc)).data!.single;
    final url = Uri.parse(dev.baseUrl)
        .resolve('open-file')
        .replace(queryParameters: {'file': 'property_photos/cover.png'});
    Map<String, dynamic> snapshot(Uri image) => bloc.toJson(
      PropertyCountriesSuccessful([
        PropertyCountry(
          id: country.id,
          name: country.name,
          flag: country.flag,
          image: image,
          propertyCount: 1,
          minimum: 0,
          currency: '',
          programme: country.programme,
        ),
      ]),
    )!;
    final stored = snapshot(url);
    expect(bloc.fromJson(stored)!.data!.single.image, url);
    expect(open(staging).fromJson(stored), isNull);
    expect(
      snapshot(Uri.parse('$url&token=private')).toString(),
      isNot(contains('private')),
    );
  });

  test('ignores malformed snapshots and transient states', () {
    final bloc = open();
    expect(
      bloc.fromJson({
        'countries': [
          {'id': 'AE'},
        ],
      }),
      isNull,
    );
    expect(bloc.toJson(const PropertyCountriesLoading()), isNull);
    expect(bloc.toJson(const PropertyCountriesInitial()), isNull);
  });
}
