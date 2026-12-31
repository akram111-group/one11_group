import 'dart:io' show IOException;
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart' show ResponseBody;
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/data/utils/file_download.dart';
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
      final typeId = int.tryParse('${r['programm_type_id']}');
      final en = lines(r['en_breakdown']), ar = lines(r['ar_breakdown']);
      costs.add(
        ProgrammeCost(
          name,
          stringField(r['ar_type_name'], name),
          requiredText(r['cost']),
          en,
          ar.isEmpty ? en : ar,
          typeId: typeId != null && typeId > 0 ? typeId : null,
        ),
      );
    }
    if (costs.isEmpty) return const CalculatorEstimateUnavailable();
    return ProgrammeQuote(costs);
  });

  @override
  Future<Either<Failure, Uint8List>> exportPdf(
    CalculatorEstimateRequest input, {
    required Map<String, int> selectedTypes,
    required String language,
  }) => request(() async {
    final members = input.household.members.toList();
    final selected = selectedTypes.entries.toList();
    if (selected.isEmpty || members.any((m) => !m.valid)) {
      throw const FormatException('Invalid calculator export');
    }
    final response = await remote.exportPdf({
      'lang': language == 'ar' ? 'ar' : 'en',
      'nationality_id': positiveId(input.applicant.nationality.id),
      'age': input.applicant.age,
      for (var i = 0; i < selected.length; i++) ...{
        'selected_program_ids[$i]': positiveId(selected[i].key),
        'selected_program_type_ids[$i]': positiveId(selected[i].value),
      },
      for (var i = 0; i < members.length; i++) ...{
        'family_members[$i][age]': members[i].age,
        'family_members[$i][relationship]': members[i].relationship,
      },
    });
    final body = apiBody(response);
    if (body is! ResponseBody) throw const FormatException('Missing PDF');
    final Uint8List bytes;
    try {
      bytes = await readBoundedBytes(body.stream, maxBytes: 10 * 1024 * 1024);
    } on IOException {
      throw const FormatException('Interrupted PDF download');
    }
    if (bytes.length < 10 ||
        String.fromCharCodes(bytes, 0, 5) != '%PDF-' ||
        !String.fromCharCodes(
          bytes,
          (bytes.length - 1024).clamp(0, bytes.length),
        ).contains('%%EOF')) {
      throw const FormatException('Invalid calculator PDF');
    }
    return bytes;
  });
}
