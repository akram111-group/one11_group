import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/repositories/visa_repository.dart';
import '../datasources/local/visa_airports.dart';
import '../datasources/visa_remote_datasource.dart';
import '../../../../core/data/utils/app_settings.dart';
import '../../domain/entities/visa_selection.dart';
import '../../domain/entities/visa_requirements.dart';

@LazySingleton(as: VisaRepository)
class VisaRepositoryImpl extends BaseRepositoryImpl implements VisaRepository {
  VisaRepositoryImpl(this.remote, this.settings);
  final VisaRemoteDataSource remote;
  final AppSettings settings;
  @override
  Future<Either<Failure, VisaOptions>> getOptions() => request(() async {
    final countries = <String, VisaCountry>{};
    for (final item in rows(apiBody(await remote.countries()))) {
      final iso = stringField(item['alpha2Code']).toUpperCase();
      if (countryFlag(iso).isEmpty) continue;
      final name = requiredText(item['name']);
      countries[iso] = VisaCountry(
        id: iso,
        name: name,
        arabicName: stringField(
          item['ar_name'],
          stringField(item['ar_nationality'], name),
        ),
        flag: countryFlag(iso),
      );
    }
    if (countries.isEmpty) throw const FormatException('No country codes');
    final values = countries.values.toList();
    return VisaOptions(
      passports: values,
      destinations: values,
      residencyPermits: values,
      initialPassportId: countries['AE']?.id,
    );
  });

  @override
  Future<Either<Failure, VisaRequirementsOutcome>> getRequirements(
    VisaCheckRequest input,
  ) => request(() async {
    final origin = input.passport.id;
    final destination = input.destination.id;
    final residence = input.residencyPermit?.id;
    final departure = visaAirports[residence ?? origin];
    final arrival = visaAirports[destination];
    if (departure == null || arrival == null || countryFlag(origin).isEmpty) {
      return const VisaRequirementsUnavailable();
    }

    // Match the website's general check. These are reference values only,
    // never loaded from or saved to the user's personal documents.
    const birthDate = '1990-01-01';
    const gender = 'M';
    // Use the same millisecond precision as the web check's ISO timestamps.
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final now = DateTime.fromMillisecondsSinceEpoch(stamp, isUtc: true);
    final expiry = DateTime.utc(now.year + 10, now.month, now.day);
    Map<String, String> point(String airport) => {
      'dateTime': now.toIso8601String(),
      'point': airport,
      'type': 'AIRPORT',
    };
    final data = row(
      apiBody(
        await remote.check({
          'channel': 'Web',
          'language': settings.language.code.toUpperCase(),
          'passengerId': 'web-$stamp',
          'transactionId': 'timatic-$stamp',
          'passengerDetails': {
            'birthCountry': origin,
            'birthDate': birthDate,
            'countriesVisited': '',
            'gender': gender,
            'nationality': origin,
            'residentCountryCode': residence ?? '',
          },
          'documentDetails': [
            {
              'applicationDate': '',
              'documentClass': '',
              'documentCode': 'PASSPORT',
              'documentExpiryDate': expiry.toIso8601String().split('T').first,
              'documentFeature': '',
              'documentIssueCountry': origin,
              'documentIssueDate': '',
              'documentLanguage': 'EN',
              'documentMRZType': 'P>',
              'documentModel': '',
              'documentRecord': '',
              'documentSeries': '',
              'nationality': origin,
              'gender': gender,
              'birthDate': birthDate,
            },
          ],
          'extensions': [
            {'parameterCode': 'queryType', 'parameterValue': 'PASSPORT'},
          ],
          'itineraryDetails': {
            'segments': [
              {
                'departure': point(departure),
                'arrival': point(arrival),
                'durationOfStay': {'duration': 7, 'timeUnit': 'DAYS'},
                'luggageCollected': false,
                'segmentType': 'ENTRY',
                'operatingCarrier': '',
                'processingEntity': 'AirTravel',
                'purposeOfStay': 'VACATION',
                'returnOnwardTicket': 'TICKET',
              },
            ],
          },
          'clientFeedbackLookup': {
            'passportHolder': origin,
            'travellingTo': destination,
          },
        }),
      ),
    );
    return parseReport(data);
  });

  static Uri? _externalLink(Object? links) {
    if (links is! List) return null;
    for (final entry in links.whereType<ApiRow>()) {
      final url = Uri.tryParse(stringField(entry['url']));
      if (url != null &&
          url.scheme == 'https' &&
          url.host.isNotEmpty &&
          url.userInfo.isEmpty) {
        return url;
      }
    }
    return null;
  }

  static VisaRequirementsOutcome parseReport(ApiRow data) {
    final sections = <VisaRequirementSection>[];
    final items = <VisaRequirementItem>[];
    void finishSection([String title = '']) {
      if (items.isEmpty) return;
      sections.add(
        VisaRequirementSection(
          id: sections.isEmpty && title.isEmpty
              ? 'requirements'
              : 'section-${sections.length}',
          title: title.isEmpty
              ? const VisaText('Entry requirements', 'متطلبات الدخول')
              : VisaText(title, title),
          items: items,
        ),
      );
      items.clear();
    }

    final seen = <String>{};
    var icon = VisaRequirementIcon.document;
    void add(String heading, String body, {bool feedback = false, Uri? link}) {
      if (body.isEmpty || !seen.add(body)) return;
      items.add(
        VisaRequirementItem(
          id: 'item-${seen.length - 1}',
          icon: icon,
          title: feedback
              ? const VisaText('Client feedback', 'ملاحظات العملاء')
              : heading.isEmpty
              ? const VisaText('Travel document', 'وثيقة السفر')
              : VisaText(heading, heading),
          description: VisaText(body, body),
          link: link,
          linkLabel: link == null ? null : VisaText(link.host, link.host),
        ),
      );
    }

    void read(Object? node, String heading) {
      if (node is List) {
        for (final child in node) {
          read(child, heading);
        }
      } else if (node is ApiRow) {
        // Timatic can nest the regulations under individual document results.
        // Keep the rule-set heading and icon through both levels.
        final type = node['ruleSetType'];
        final section = type is ApiRow ? plainText(type['name']) : '';
        final previousIcon = icon;
        if (section.isNotEmpty && type is ApiRow) {
          finishSection();
          icon = switch (type['code']) {
            'REQVIS' || 'INFVIS' => VisaRequirementIcon.visa,
            'VALDOC' => VisaRequirementIcon.arrival,
            'REQYF' || 'INFMAL' => VisaRequirementIcon.health,
            _ => VisaRequirementIcon.document,
          };
        }
        final title = stringField(
          node['title'],
          stringField(
            node['documentType'],
            stringField(
              node['ruleSetName'],
              stringField(node['name'], section.isEmpty ? heading : section),
            ),
          ),
        );
        final link = _externalLink(node['externalLinks']);
        for (final key in [
          'text',
          'content',
          'notes',
          'description',
          'regulationText',
          'texts',
          'information',
          'requirementText',
          'message',
        ]) {
          final field = node[key];
          for (final part in field is List ? field : [field]) {
            if (part is String) add(title, plainText(part), link: link);
          }
        }
        for (final entry in node.entries) {
          // Link descriptions are metadata, not additional Timatic rules.
          if (entry.key == 'externalLinks') continue;
          final value = entry.value;
          if (value is List || value is ApiRow) {
            read(value, title);
          }
        }
        if (section.isNotEmpty) finishSection(section);
        icon = previousIcon;
      }
    }

    final report = data['report'] is ApiRow ? row(data['report']) : data;
    final decision = report['visaDecision'];
    final label = decision is ApiRow ? plainText(decision['label']) : '';
    // Preserve titled groups in provider order. Flat rules and segment
    // results still work without requiring a particular report structure.
    final groups = report['sections'];
    for (final group in groups is List ? groups : [groups]) {
      final title =
          group is ApiRow &&
              group.values.any(
                (value) => value is List && value.any((item) => item is ApiRow),
              )
          ? plainText(group['title'])
          : '';
      if (title.isNotEmpty) finishSection();
      read(group, '');
      if (title.isNotEmpty) finishSection(title);
    }
    read(data['segmentResults'], '');
    if (label.isEmpty && sections.isEmpty && items.isEmpty) {
      return const VisaRequirementsUnavailable();
    }
    add('', plainText(data['clientFeedback']), feedback: true);
    finishSection();
    return VisaRequirements(
      title: label.isEmpty
          ? const VisaText('Travel requirements', 'متطلبات السفر')
          : VisaText(label, label),
      description: const VisaText(
        'General guidance for a seven-day holiday with a return ticket.',
        'إرشادات عامة لعطلة مدتها سبعة أيام مع تذكرة عودة.',
      ),
      attribution: const VisaText('IATA Timatic', 'IATA Timatic'),
      sections: sections,
    );
  }
}
