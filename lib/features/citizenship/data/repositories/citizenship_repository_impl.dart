import '../../../../core/data/utils/network/pending_reads.dart';
import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/domain/utils/catalogue_preview.dart';
import '../../domain/repositories/citizenship_repository.dart';
import '../datasources/citizenship_remote_datasource.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/public_catalogue_cache.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../domain/entities/citizenship_programme.dart';

@LazySingleton(as: CitizenshipRepository)
class CitizenshipRepositoryImpl extends BaseRepositoryImpl
    implements
        CitizenshipRepository,
        PublicCatalogueSource,
        CataloguePreview<CitizenshipCountry> {
  CitizenshipRepositoryImpl(this.remote, this.configuration);
  final CitizenshipRemoteDataSource remote;
  @override
  final Configuration configuration;
  List<CitizenshipCountry> _latest = const [];

  @override
  CitizenshipCountry? previewFor(String id) =>
      _latest.where((item) => item.id == id).firstOrNull;

  int? _serviceId;
  final _overviews = PendingReads<String, ApiRow>();
  Future<ApiRow> _overview() => _overviews.run('overview', _loadOverview);

  Future<ApiRow> _loadOverview() async {
    final data = row(apiBody(await remote.overview()));
    _serviceId = positiveId(data['id']);
    return data;
  }

  ProgrammeText _text(ApiRow item, String field) {
    final en = plainText(item[field]);
    final ar = plainText(item['ar_$field']);
    return ProgrammeText(en, ar.isEmpty ? en : ar);
  }

  @override
  Future<Either<Failure, CitizenshipOverview>> getOverview() =>
      request(() async {
        final data = await _overview();
        final description = _text(data, 'description'),
            steps = _text(data, 'stepsProcedure');
        return CitizenshipOverview(
          title: ProgrammeText(
            requiredText(data['name']),
            stringField(data['ar_name'], 'الجنسية بالاستثمار'),
          ),
          description: _text(data, 'intro'),
          image: Uri(
            scheme: 'asset',
            path: Assets.icons.png.citizenship.landingHero.path,
          ),
          highlights: const [],
          sections: [
            if (description.english.isNotEmpty)
              ProgrammeSection(
                kind: ProgrammeSectionKind.overview,
                title: const ProgrammeText(
                  'Programme overview',
                  'نظرة عامة على البرنامج',
                ),
                description: description,
              ),
            if (steps.english.isNotEmpty)
              ProgrammeSection(
                kind: ProgrammeSectionKind.process,
                title: const ProgrammeText('Steps', 'الخطوات'),
                description: steps,
              ),
          ],
        );
      });

  final _countries = PendingReads<String, List<CitizenshipCountry>>();
  Future<List<CitizenshipCountry>> _read() =>
      _countries.run('countries', _loadCountries);

  Future<List<CitizenshipCountry>> _loadCountries() async {
    if (_serviceId == null) await _overview();
    final id = _serviceId!;
    final data = row(apiBody(await remote.flags(id)));
    final ids = <int>{};
    final countries = <CitizenshipCountry>[];
    for (final item in rows(data['getFlags'])) {
      final programmeId = positiveId(item['id']);
      if (!ids.add(programmeId) || positiveId(item['service_id']) != id) {
        throw const FormatException('Invalid programme');
      }
      final name = requiredText(item['country_name']);
      countries.add(
        CitizenshipCountry(
          id: programmeId.toString(),
          name: ProgrammeText(name, stringField(item['ar_country_name'], name)),
          flag: '',
          image: apiImage(item['image'], configuration.baseUrl) ?? Uri(),
          content: ProgrammeContent(
            _text(item, 'intro'),
            _text(item, 'details'),
            _text(item, 'required_documents'),
          ),
        ),
      );
    }
    return _latest = List<CitizenshipCountry>.unmodifiable(countries);
  }

  @override
  Future<Either<Failure, List<CitizenshipCountry>>> getCountries() =>
      request(_read);

  @override
  Future<Either<Failure, CitizenshipCountryDetail>> getCountry(String id) =>
      request(() async {
        final countries = await _read();
        final country = countries.where((item) => item.id == id).firstOrNull;
        if (country == null) throw const FormatException('Unknown programme');
        return CitizenshipCountryDetail(country: country);
      });
}
