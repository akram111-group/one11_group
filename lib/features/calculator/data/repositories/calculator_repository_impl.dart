import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/repositories/calculator_repository.dart';
import '../datasources/calculator_remote_datasource.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/data/utils/public_catalogue_cache.dart';
import '../../domain/entities/calculator_programme.dart';
import '../../domain/entities/calculator_applicant.dart';
import '../../domain/entities/calculator_estimate.dart';
import '../../domain/entities/calculator_household.dart';

@LazySingleton(as: CalculatorRepository)
class CalculatorRepositoryImpl extends BaseRepositoryImpl
    implements CalculatorRepository, PublicCatalogueSource {
  CalculatorRepositoryImpl(this.remote, this.configuration);
  final CalculatorRemoteDataSource remote;
  @override
  final Configuration configuration;
  @override
  Future<Either<Failure, CalculatorCatalogue>> getCatalogue() =>
      request(() async {
        final programmes = rows(apiBody(await remote.programmes()));
        return CalculatorCatalogue(
          programmes: [
            for (final p in programmes)
              CalculatorProgramme(
                id: positiveId(p['id']).toString(),
                name: requiredText(p['en_country_name']),
                arabicName: stringField(
                  p['ar_country_name'],
                  requiredText(p['en_country_name']),
                ),
                currency: 'USD',
                image: apiImage(p['img'], configuration.baseUrl) ?? Uri(),
              ),
          ],
        );
      });

  @override
  Future<Either<Failure, CalculatorApplicantOptions>> getApplicantOptions(
    String programmeId,
  ) => request(() async {
    final choices = rows(apiBody(await remote.nationalities()));
    final nationalities = <CalculatorNationality>[];
    String? initialNationalityId;
    for (final c in choices) {
      final label = stringField(c['nationality'], stringField(c['name']));
      if (label.isEmpty) continue;
      final id = positiveId(c['id']).toString();
      final isUae = c['alpha2Code'] == 'AE';
      if (isUae) initialNationalityId = id;
      nationalities.add(
        CalculatorNationality(
          id,
          isUae ? 'United Arab Emirates' : label,
          isUae
              ? 'الإمارات العربية المتحدة'
              : stringField(c['ar_nationality'], label),
          searchAlias: isUae ? label : null,
        ),
      );
    }
    return CalculatorApplicantOptions(
      nationalities: nationalities,
      initialNationalityId: initialNationalityId,
    );
  });

  @override
  Future<Either<Failure, CalculatorHouseholdOptions>> getHouseholdOptions(
    String programmeId,
  ) async => Right(
    CalculatorHouseholdOptions(
      requiresDetails: true,
      initialDraft: CalculatorHouseholdDraft(const {}),
      maximumCounts: const {
        CalculatorFamilyMember.spouse: 1,
        CalculatorFamilyMember.childUnder18: 10,
        CalculatorFamilyMember.childAdult: 10,
        CalculatorFamilyMember.parent: 4,
      },
    ),
  );

  @override
  Future<Either<Failure, CalculatorEstimateOutcome>> getEstimate(
    CalculatorEstimateRequest input,
  ) => request(() async {
    final applicant = input.applicant;
    final id = positiveId(applicant.programme.id);
    final members = input.household.members.toList();
    if (applicant.age < 0 || members.any((m) => !m.valid)) {
      throw const FormatException('Invalid household');
    }
    final result = apiBody(
      await remote.calculate({
        'programm_id': id,
        'nationality_id': positiveId(applicant.nationality.id),
        'age': applicant.age,
        if (members.isNotEmpty)
          'familyMembers': [
            for (final m in members)
              {'age': m.age, 'relationship': m.relationship},
          ],
      }),
    );
    if (result is ApiRow) {
      final message = requiredText(result['en_message']);
      return ProgrammeIneligible(
        message,
        stringField(result['ar_message'], message),
      );
    }
    List<String> lines(Object? raw) => raw is List
        ? raw.map(plainText).where((s) => s.isNotEmpty).toList(growable: false)
        : const [];
    final costs = <ProgrammeCost>[];
    for (final r in rows(result)) {
      if (positiveId(r['programm_id']) != id) {
        throw const FormatException('Unexpected programme');
      }
      final name = requiredText(r['en_type_name']);
      final en = lines(r['en_breakdown']), ar = lines(r['ar_breakdown']);
      costs.add(
        ProgrammeCost(
          name,
          stringField(r['ar_type_name'], name),
          requiredText(r['cost']),
          en,
          ar.isEmpty ? en : ar,
        ),
      );
    }
    if (costs.isEmpty) return const CalculatorEstimateUnavailable();
    return ProgrammeQuote(costs);
  });
}
