import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/repositories/visa_repository.dart';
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
      requiresItinerary: true,
    );
  });

  @override
  Future<Either<Failure, VisaRequirementsOutcome>> getRequirements(
    VisaCheckRequest input,
  ) => request(() async {
    final trip = input.trip;
    final origin = input.passport.id;
    final destination = input.destination.id;
    final residence = input.residencyPermit?.id ?? origin;
    if (trip == null ||
        !trip.valid ||
        [origin, destination, residence].any((id) => countryFlag(id).isEmpty)) {
      throw const FormatException('Invalid itinerary');
    }
    final stamp = DateTime.now().microsecondsSinceEpoch;
    String date(DateTime value) => value.toIso8601String().split('T').first;
    Map<String, String> point(String airport) => {
      'dateTime': '${date(trip.visit)}T08:00:00.000Z',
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
            'birthCountry': trip.birthCountry,
            'birthDate': date(trip.birth),
            'countriesVisited': '',
            'gender': trip.gender,
            'nationality': origin,
            'residentCountryCode': residence,
          },
          'documentDetails': [
            {
              'applicationDate': '',
              'documentClass': '',
              'documentCode': 'PASSPORT',
              'documentExpiryDate': date(trip.expiry),
              'documentFeature': '',
              'documentIssueCountry': origin,
              'documentIssueDate': '',
              'documentLanguage': 'EN',
              'documentMRZType': 'P>',
              'documentModel': '',
              'documentRecord': '',
              'documentSeries': '',
              'nationality': origin,
              'gender': trip.gender,
              'birthDate': date(trip.birth),
            },
          ],
          'extensions': [
            {'parameterCode': 'queryType', 'parameterValue': 'PASSPORT'},
          ],
          'itineraryDetails': {
            'segments': [
              {
                'departure': point(trip.from),
                'arrival': point(trip.to),
                'durationOfStay': {'duration': trip.days, 'timeUnit': 'DAYS'},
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

  static VisaRequirementsOutcome parseReport(ApiRow data) {
    final items = <VisaRequirementItem>[];
    final seen = <String>{};
    void add(String heading, String body, {bool feedback = false}) {
      if (body.isEmpty || !seen.add(body)) return;
      items.add(
        VisaRequirementItem(
          id: 'item-${items.length}',
          icon: VisaRequirementIcon.document,
          title: feedback
              ? const VisaText('Client feedback', 'ملاحظات العملاء')
              : heading.isEmpty
              ? const VisaText('Travel document', 'وثيقة السفر')
              : VisaText(heading, heading),
          description: VisaText(body, body),
        ),
      );
    }

    void read(Object? node, String heading) {
      if (node is List) {
        for (final child in node) {
          read(child, heading);
        }
      } else if (node is ApiRow) {
        final title = stringField(
          node['title'],
          stringField(
            node['documentType'],
            stringField(node['ruleSetName'], heading),
          ),
        );
        for (final key in [
          'text',
          'description',
          'regulationText',
          'texts',
          'information',
          'requirementText',
          'message',
        ]) {
          final field = node[key];
          for (final part in field is List ? field : [field]) {
            if (part is String) add(title, plainText(part));
          }
        }
        for (final entry in node.entries) {
          if (entry.value is List || entry.value is ApiRow) {
            read(entry.value, title);
          }
        }
      }
    }

    final report = data['report'] is ApiRow ? row(data['report']) : data;
    final decision = report['visaDecision'];
    final label = decision is ApiRow ? plainText(decision['label']) : '';
    read(report['sections'], '');
    read(data['segmentResults'], '');
    if (label.isEmpty && items.isEmpty) {
      return const VisaRequirementsUnavailable();
    }
    add('', plainText(data['clientFeedback']), feedback: true);
    return VisaRequirements(
      title: label.isEmpty
          ? const VisaText('Travel requirements', 'متطلبات السفر')
          : VisaText(label, label),
      description: const VisaText(
        'Check the requirements for your selected itinerary.',
        'راجع متطلبات رحلتك المحددة.',
      ),
      attribution: const VisaText('IATA Timatic', 'IATA Timatic'),
      sections: items.isEmpty
          ? []
          : [
              VisaRequirementSection(
                id: 'requirements',
                title: const VisaText('Entry requirements', 'متطلبات الدخول'),
                items: items,
              ),
            ],
    );
  }
}
