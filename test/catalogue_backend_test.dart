import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/applications/domain/entities/application.dart';
import 'package:one11_group/features/visa/domain/entities/visa_selection.dart';
import 'package:one11_group/features/visa/data/repositories/visa_repository_impl.dart';
import 'package:one11_group/features/visa/domain/entities/visa_requirements.dart';
import 'package:one11_group/features/visa/domain/repositories/visa_repository.dart';
import 'package:one11_group/features/visa/presentation/blocs/visa_selection/visa_selection_bloc.dart';
import 'package:one11_group/features/calculator/domain/repositories/calculator_repository.dart';
import 'package:one11_group/features/citizenship/domain/repositories/citizenship_repository.dart';
import 'package:one11_group/features/real_estate/domain/repositories/real_estate_repository.dart';
import 'package:one11_group/features/applications/domain/repositories/applications_repository.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_applicant.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_estimate.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_household.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late HomeFixtureAdapter http;
  final json = HomeFixtureAdapter.json;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await configureInjection('dev');
    http = HomeFixtureAdapter();
    getIt<Dio>().httpClientAdapter = http;
  });
  tearDown(resetInjection);
  Future<void> signIn() async {
    await getIt<AuthBloc>().signIn(
      const SessionTokens(accessToken: 'fixture-only'),
    );
  }

  const countries = [
    {'id': 12, 'name': 'India', 'alpha2Code': 'IN', 'nationality': 'Indian'},
    {'id': 20, 'name': 'United Kingdom', 'alpha2Code': 'GB'},
    {'id': 222, 'name': 'UAE', 'alpha2Code': 'AE'},
  ];
  test('Visa defaults only the passport and waits for a destination', () async {
    http.handler = (_) async => json(countries);
    final bloc = getIt<VisaSelectionBloc>();
    addTearDown(bloc.close);
    bloc.add(VisaSelectionRequested());
    await bloc.stream.firstWhere(
      (s) => s is VisaSelectionSuccessful || s is VisaSelectionFailure,
    );
    final initial = bloc.state.data!;
    expect(initial.selection.passportId, 'AE');
    expect(initial.selection.destinationId, isNull);
    expect(initial.selection.residencyId, isNull);
    expect(initial.request, isNull);
    bloc.add(VisaCountrySelected(VisaField.destination, 'GB'));
    await bloc.stream.first;
    final selected = bloc.state.data!.request!;
    expect(selected.passport.id, 'AE');
    expect(selected.destination.id, 'GB');
    expect(http.requests.single.method, 'GET');
  });
  test('Visa does not invent UAE when the catalogue omits it', () async {
    http.handler = (_) async => json(countries.take(2).toList());
    final options = (await getIt<VisaRepository>().getOptions()).getOrElse(
      () => fail('options'),
    );
    expect(options.initialPassportId, isNull);
  });
  test(
    'Visa builds a general check from passport, permit and destination',
    () async {
      await signIn();
      final repo = getIt<VisaRepository>();
      http.handler = (r) async => json(countries);
      final options = (await repo.getOptions()).getOrElse(
        () => fail('options'),
      );
      final list = options.passports;
      final request = VisaCheckRequest(
        passport: list.first,
        destination: list[1],
        residencyPermit: list.last,
      );
      http.handler = (r) async => json({
        'segmentResults': [
          {
            'ruleSetEvaluations': [
              {'ruleSetName': 'Passport', 'text': '<b>Example</b>'},
            ],
          },
        ],
      });
      final response =
          (await repo.getRequirements(
                request,
              )).getOrElse(() => fail('requirements'))
              as VisaRequirements;
      expect(
        response.sections.single.items.single.description.english,
        'Example',
      );
      final call = http.requests.last;
      expect(call.method, 'POST');
      expect(call.path, 'timatic/document-check');
      expect(call.headers['Authorization'], isNull);
      expect(call.data['passengerDetails']['nationality'], 'IN');
      expect(call.data['passengerDetails']['birthCountry'], 'IN');
      expect(call.data['passengerDetails']['residentCountryCode'], 'AE');
      expect(call.data['clientFeedbackLookup']['travellingTo'], 'GB');
      final passenger = call.data['passengerDetails'];
      expect(passenger['birthDate'], '1990-01-01');
      expect(passenger['gender'], 'M');
      final document = call.data['documentDetails'][0];
      expect(document['birthDate'], passenger['birthDate']);
      final expiry = DateTime.parse(document['documentExpiryDate']);
      expect(expiry.year, DateTime.now().toUtc().year + 10);
      final segment = call.data['itineraryDetails']['segments'][0];
      expect(segment['departure']['point'], 'DXB');
      expect(segment['arrival']['point'], 'LHR');
      expect(segment['departure']['dateTime'], matches(RegExp(r'\.\d{3}Z$')));
      expect(segment['arrival']['dateTime'], segment['departure']['dateTime']);
      http.handler = (_) async => json({
        'report': {
          'visaDecision': {'label': 'Second response'},
        },
      });
      final changed = await repo.getRequirements(
        VisaCheckRequest(passport: list.last, destination: list.first),
      );
      final next =
          changed.getOrElse(() => fail('second response')) as VisaRequirements;
      expect(next.title.english, 'Second response');
      expect(next.sections, isEmpty);
      expect(
        http.requests.last.data['passengerDetails']['residentCountryCode'],
        '',
      );
      expect(
        http
            .requests
            .last
            .data['itineraryDetails']['segments'][0]['departure']['point'],
        'DXB',
      );
      expect(http.requests.last.data['clientFeedbackLookup'], {
        'passportHolder': 'AE',
        'travellingTo': 'IN',
      });
      expect(http.requests.last.data['passengerDetails']['nationality'], 'AE');
      expect(
        http
            .requests
            .last
            .data['itineraryDetails']['segments'][0]['arrival']['point'],
        'DEL',
      );
      expect(segment['durationOfStay']['duration'], 7);
      http.handler = (r) async => json({
        'segmentResults': [],
        'clientFeedback': 'No official decision',
      });
      expect(
        (await repo.getRequirements(request)).getOrElse(() => fail('empty')),
        isA<VisaRequirementsUnavailable>(),
      );
    },
  );
  test(
    'Missing airport mapping never substitutes a different country',
    () async {
      final repo = getIt<VisaRepository>();
      const unknown = VisaCountry(
        id: 'ZZ',
        name: 'Unknown',
        arabicName: 'Unknown',
        flag: '',
      );
      const uae = VisaCountry(
        id: 'AE',
        name: 'UAE',
        arabicName: 'UAE',
        flag: '',
      );
      final result = await repo.getRequirements(
        const VisaCheckRequest(passport: uae, destination: unknown),
      );
      expect(
        result.getOrElse(() => fail('unavailable')),
        isA<VisaRequirementsUnavailable>(),
      );
      expect(http.requests, isEmpty);
    },
  );
  test(
    'Visa keeps titled groups in provider order and avoids duplicate segment rules',
    () {
      final result =
          VisaRepositoryImpl.parseReport({
                'report': {
                  'sections': [
                    {
                      'title': 'Visa requirements',
                      'items': [
                        {'title': 'Visa', 'text': 'First rule'},
                      ],
                    },
                    {'title': 'Empty', 'items': []},
                    {
                      'title': 'Travel document',
                      'items': [
                        {'title': 'Passport', 'description': 'Second rule'},
                      ],
                    },
                  ],
                },
                'segmentResults': [
                  {'ruleSetName': 'Passport', 'text': 'Second rule'},
                ],
              })
              as VisaRequirements;
      expect(result.sections.map((section) => section.title.english), [
        'Visa requirements',
        'Travel document',
      ]);
      final rules = result.sections.expand((section) => section.items);
      expect(rules.map((item) => item.title.english), ['Visa', 'Passport']);
      expect(rules.map((item) => item.description.english), [
        'First rule',
        'Second rule',
      ]);
      expect(rules.map((item) => item.id).toSet(), hasLength(2));
    },
  );

  test(
    'calculator selects reference countries by name and code, retaining API IDs',
    () async {
      final repo = getIt<CalculatorRepository>();
      http.handler = (r) async => json(
        r.path.endsWith('programs')
            ? [
                {'id': 5, 'en_country_name': 'Other'},
                {'id': 9, 'en_country_name': 'Saint Kitts and Nevis'},
              ]
            : [
                {
                  'id': 81,
                  'name': 'UAE',
                  'nationality': 'UAE',
                  'alpha2Code': 'AE',
                },
              ],
      );
      final catalogue = (await repo.getCatalogue()).getOrElse(
        () => fail('catalogue'),
      );
      expect(catalogue.defaultId, '9');
      final options = (await repo.getApplicantOptions(
        '9',
      )).getOrElse(() => fail('nationality'));
      expect(options.initialNationalityId, '81');
      expect(options.nationalities.single.name, 'United Arab Emirates');
      expect(options.nationalities.single.searchAlias, 'UAE');
    },
  );
  test(
    'calculator requires ages, serializes relationships and reads costs or rejection',
    () async {
      final repo = getIt<CalculatorRepository>();
      http.handler = (r) async => json(
        r.path.endsWith('programs')
            ? [
                {'id': 8, 'en_country_name': 'Example'},
              ]
            : countries,
      );
      final p = (await repo.getCatalogue())
          .getOrElse(() => fail('catalogue'))
          .programmes
          .single;
      final n = (await repo.getApplicantOptions(
        p.id,
      )).getOrElse(() => fail('nationalities')).nationalities.first;
      const child = CalculatorFamilyMember.childUnder18;
      CalculatorEstimateRequest input([RelativeDetails? info]) =>
          CalculatorEstimateRequest(
            applicant: CalculatorApplicantDetails(
              programme: p,
              nationality: n,
              age: 33,
            ),
            household: CalculatorHouseholdDraft(const {
              child: 1,
            }, details: info == null ? const {} : {(child, 0): info}),
          );
      expect((await repo.getEstimate(input())).isLeft(), isTrue);
      expect(
        (await repo.getEstimate(
          input(const RelativeDetails(child, age: 18, childRelation: 'son')),
        )).isLeft(),
        isTrue,
      );
      expect(http.requests, hasLength(2));
      http.handler = (r) async => json([
        {
          'programm_id': 8,
          'programm_type_id': 19,
          'cost': r'$10,000',
          'en_type_name': 'Example',
          'en_breakdown': ['<p>Fees &amp; taxes</p>'],
        },
      ]);
      final family = input(
        const RelativeDetails(child, age: 10, childRelation: 'daughter'),
      );
      final quote =
          (await repo.getEstimate(family)).getOrElse(() => fail('quote'))
              as ProgrammeQuote;
      expect(quote.costs.single.arabicLines, ['Fees & taxes']);
      expect(quote.costs.single.typeId, 19);
      expect(http.requests.last.path, 'program-calculator');
      expect(http.requests.last.data, {
        'programm_id': 8,
        'nationality_id': 12,
        'age': 33,
        'familyMembers': [
          {'age': 10, 'relationship': 'daughter'},
        ],
      });
      http.handler = (r) async =>
          json({'en_message': 'Not eligible', 'ar_message': 'غير مؤهل'});
      final denied =
          (await repo.getEstimate(family)).getOrElse(() => fail('denial'))
              as ProgrammeIneligible;
      expect(denied.arabicMessage, 'غير مؤهل');
      await signIn();
      const pdf = '%PDF-1.4\nfixture\n%%EOF';
      http.handler = (r) async => ResponseBody.fromString(pdf, 200);
      final exported = await repo.exportPdf(
        family,
        selectedTypes: {'8': 19, '12': 33},
        language: 'ar',
      );
      expect(exported.getOrElse(() => fail('PDF')), pdf.codeUnits);
      final export = http.requests.last;
      expect(export.method, 'GET');
      expect(export.path, 'export/service/program-calculator');
      expect(export.headers['Authorization'], isNull);
      expect(export.uri.queryParameters, {
        'lang': 'ar',
        'nationality_id': '12',
        'age': '33',
        'selected_program_ids[0]': '8',
        'selected_program_type_ids[0]': '19',
        'selected_program_ids[1]': '12',
        'selected_program_type_ids[1]': '33',
        'family_members[0][relationship]': 'daughter',
        'family_members[0][age]': '10',
      });
      for (final bad in ['<html>Error</html>', '%PDF-1.4 incomplete']) {
        http.handler = (r) async => ResponseBody.fromString(bad, 200);
        expect(
          (await repo.exportPdf(
            family,
            selectedTypes: {'8': 19},
            language: 'en',
          )).isLeft(),
          isTrue,
        );
      }
    },
  );
  test(
    'citizenship resolves the service id, rejects unrelated flags and strips scripts',
    () async {
      final repo = getIt<CitizenshipRepository>();
      var id = 74;
      http.handler = (r) async => json(
        r.path.startsWith('services/')
            ? {'id': 74, 'name': 'Citizenship'}
            : {
                'getFlags': [
                  {
                    'id': 199,
                    'service_id': id,
                    'country_name': 'Example',
                    'details': '<b>Text</b><script>bad()</script>',
                  },
                ],
              },
      );
      final country = (await repo.getCountries())
          .getOrElse(() => fail('flags'))
          .single;
      expect(http.requests.last.path, 'get-flag/74');
      expect(country.id, '199');
      expect(country.content!.details.arabic, 'Text');
      expect(country.minimumInvestment, isNull);
      id = 75;
      expect((await repo.getCountry('199')).isLeft(), isTrue);
    },
  );
  test(
    'properties group all pages by code and avoid inventing prices, photos or currency',
    () async {
      final repo = getIt<RealEstateRepository>();
      Map<String, dynamic> listing(int i) => {
        'id': i,
        'slug': 'test-$i',
        'title_en': 'Sample',
        'country': {'code': 'gr', 'name_en': 'Greece'},
        'price': '545000.00',
        'price_on_application': i == 2,
      };
      http.handler = (r) async {
        if (r.path == 'properties/test-1') {
          return json({'success': true, 'data': listing(1)});
        }
        final page = r.queryParameters['page'] as int;
        return json({
          'current_page': page,
          'last_page': 2,
          'data': [listing(page)],
        });
      };
      final group = (await repo.getCountries())
          .getOrElse(() => fail('countries'))
          .single;
      expect(group.propertyCount, 2);
      final catalogue = (await repo.getProperties(
        group.id,
      )).getOrElse(() => fail('list'));
      expect(http.requests.last.queryParameters['country'], 'gr');
      expect(catalogue.properties.first.price, 545000);
      expect(catalogue.properties.last.price, isNull);
      final detail = (await repo.getProperty(
        'test-1',
      )).getOrElse(() => fail('property'));
      expect(detail.property.currency, isEmpty);
      expect(detail.property.images, isEmpty);
      expect((await repo.getProperty('../other')).isLeft(), isTrue);
    },
  );
  test(
    'property thumbnails and detail reuse the public file URL for the same photo',
    () async {
      const path = 'property_photos/park 6.png';
      const property = {
        'id': 7,
        'slug': 'curve-park',
        'title_en': 'Curve Park',
        'country': {'code': 'gr', 'name_en': 'Greece'},
      };
      http.handler = (r) async => r.path == 'properties'
          ? json({
              'current_page': 1,
              'last_page': 1,
              'data': [
                {
                  ...property,
                  'photo': {
                    'url': path,
                    'full_url': 'https://bucket.example.invalid/cover.png',
                  },
                },
              ],
            })
          : json({
              'success': true,
              'data': {
                ...property,
                'photos': [
                  {'url': path, 'full_url': null},
                ],
              },
            });
      final repo = getIt<RealEstateRepository>();
      final country = (await repo.getCountries())
          .getOrElse(() => fail('countries'))
          .single;
      expect(country.image.path, '/api/open-file');
      expect(country.image.queryParameters, {'file': path});
      final listing = (await repo.getProperties(
        'gr',
      )).getOrElse(() => fail('properties'));
      final detail = (await repo.getProperty(
        'curve-park',
      )).getOrElse(() => fail('detail'));
      expect(listing.properties.single.images.single, country.image);
      expect(detail.property.images.single, country.image);
    },
  );
  test(
    'public property cards have one cover, details have a gallery',
    () async {
      final repo = getIt<RealEstateRepository>();
      const photo = {'full_url': 'https://example.com/property.jpg'};
      const property = {
        'id': 7,
        'title_en': 'Example',
        'country': {'code': 'gr', 'name_en': 'Greece'},
        'price': '250000.00',
        'photo': photo,
      };
      http.handler = (r) async {
        if (r.path == 'properties') {
          return json({
            'current_page': 1,
            'last_page': 1,
            'data': [
              {...property, 'id': 6, 'slug': 'no-cover', 'photo': null},
              property,
            ],
          });
        }
        return json({
          'success': true,
          'data': {
            ...property,
            'slug': 'example',
            'price_on_application': '1',
            'photos': [
              photo,
              photo,
              {'full_url': 'https://example.com/second.jpg'},
            ],
          },
        });
      };
      final country = (await repo.getCountries())
          .getOrElse(() => fail('countries'))
          .single;
      expect(country.image.toString(), photo['full_url']);
      final listing = (await repo.getProperties(
        'gr',
      )).getOrElse(() => fail('properties'));
      final card = listing.properties.last;
      expect(card.id, '7');
      expect(card.images, hasLength(1));
      expect(card.sourcePhotoCount, isNull);
      final detail = (await repo.getProperty(
        card.id,
      )).getOrElse(() => fail('detail'));
      expect(http.requests.last.path, 'properties/7');
      expect(detail.property.sourcePhotoCount, 2);
      expect(detail.property.price, isNull);
      expect((await repo.getProperty('8')).isLeft(), isTrue);
    },
  );
  const record = {
    'id': 91,
    'created_at': '2026-01-04T08:00:00Z',
    'app_sub_id': 'X123',
    'status': 'approved',
    'service': {'en_name': 'Attestation'},
  };
  ResponseBody profile(String role) => json({
    'data': {
      'id': 61,
      'name': 'Test',
      'email': 'test@example.org',
      'roles': [
        {'name': role},
      ],
    },
  });
  test(
    'applications require a signed-in client and reject unrelated records',
    () async {
      final repo = getIt<ApplicationsRepository>();
      expect((await repo.getApplications()).isLeft(), isTrue);
      expect(http.requests, isEmpty);
      await signIn();
      http.handler = (r) async => profile('Admin');
      expect((await repo.getApplications()).isLeft(), isTrue);
      expect(http.requests.single.path, 'profile');
      http.handler = (r) async => r.path == 'profile'
          ? profile('Client')
          : json({
              'data': [
                {
                  'id': 62,
                  'applicationUsers': [
                    {'application': record},
                  ],
                },
              ],
            });
      expect((await repo.getApplications()).isLeft(), isTrue);
      expect(http.requests.last.path, 'applications');
    },
  );
  test(
    'client applications deduplicate links, skip deleted records and guard detail',
    () async {
      await signIn();
      final repo = getIt<ApplicationsRepository>();
      http.handler = (r) async => switch (r.path) {
        'profile' => profile('Client'),
        'applications' => json({
          'data': [
            {
              'id': 61,
              'application_users': [
                {'application': record, 'user_id': 61},
                {'application': record},
                {
                  'application': {
                    ...record,
                    'id': 77,
                    'deleted_at': '2025-01-01',
                  },
                },
              ],
            },
          ],
        }),
        'whitepages/91' => json({
          'data': {'id': 91, 'whitepages': []},
        }),
        'applications/91' => json({'data': record}),
        _ => fail('unexpected request'),
      };
      final applications = (await repo.getApplications()).getOrElse(
        () => fail('list'),
      );
      expect(applications.single.reference, 'X123');
      expect(applications.single.status, ApplicationStatus.inProgress);
      expect((await repo.getApplication('77')).isLeft(), isTrue);
      expect(http.requests.where((r) => r.path == 'applications/77'), isEmpty);
      final item = (await repo.getApplication(
        '91',
      )).getOrElse(() => fail('detail'));
      expect(item.title, 'Attestation');
      for (final r in http.requests) {
        expect(r.headers['Authorization'], 'Bearer fixture-only');
      }
    },
  );
  test(
    'application list and details honor all documented statuses, including reopening',
    () async {
      await signIn();
      final repo = getIt<ApplicationsRepository>();
      for (final (raw, expected) in [
        ('pending', ApplicationStatus.submitted),
        ('approved', ApplicationStatus.inProgress),
        ('underreview', ApplicationStatus.inProgress),
        ('inprogress', ApplicationStatus.inProgress),
        ('completed', ApplicationStatus.completed),
        ('inprogress', ApplicationStatus.inProgress),
        ('unapprove', ApplicationStatus.rejected),
        ('future-value', ApplicationStatus.unknown),
        (null, ApplicationStatus.unknown),
      ]) {
        final application = {
          ...record,
          'status': raw,
          'fname': 'Main',
          'lname': 'Applicant',
          'comment': raw == 'unapprove'
              ? '<b>Rescan passport</b>'
              : 'Internal comment',
          // This flag is an internal assignment request, not client action.
          'is_pending_request': 1,
        };
        http.handler = (r) async => switch (r.path) {
          'profile' => profile('Client'),
          'applications' => json({
            'data': [
              {
                'id': 61,
                'applicationUsers': [
                  {'application': application, 'user_id': 61},
                ],
              },
            ],
          }),
          'applications/91' => json({'data': application}),
          'whitepages/91' => json({
            'data': {'id': 91, 'whitepages': []},
          }),
          _ => fail('Unexpected path'),
        };
        final list = (await repo.getApplications()).getOrElse(
          () => fail('List $raw'),
        );
        final detail = (await repo.getApplication(
          '91',
        )).getOrElse(() => fail('Detail $raw'));
        for (final item in [list.single, detail]) {
          expect(item.status, expected, reason: 'status $raw');
          expect(item.owner.id, '61');
          expect(item.applicantLabel(false), 'Main Applicant');
          expect(item.note, raw == 'unapprove' ? 'Rescan passport' : '');
        }
      }
    },
  );
  const owned = {
    'data': [
      {
        'id': 61,
        'application_users': [
          {'application': record, 'user_id': 61},
        ],
      },
    ],
  };
  test(
    'family detail isolates documents and discards paths and transfer links',
    () async {
      await signIn();
      final repo = getIt<ApplicationsRepository>();
      const doc = {
        'id': 13,
        'application_id': 91,
        'document': 'files/folder/passport.pdf?signature=secret',
        'document_url': 'https://example.org/private-url',
        'status': 'rejected',
        'comment': '<b>Rescan</b>',
      };
      final selected = {
        ...record,
        'application_documents': [
          doc,
          doc,
          {...doc, 'id': 14, 'application_id': 22},
          {...doc, 'id': 15, 'deleted_at': '2026-01-02'},
          {...doc, 'id': 16, 'iswetransfer': 1, 'status': 'request original'},
        ],
      };
      var include = true;
      http.handler = (r) async => switch (r.path) {
        'profile' => profile('Client'),
        'applications' => json(owned),
        'whitepages/91' => json({
          'data': {'id': 91, 'whitepages': []},
        }),
        'applications/91' => json({
          'data': [
            {...selected, 'id': 22},
            if (include) selected,
          ],
        }),
        _ => fail('Unexpected path'),
      };
      final item = (await repo.getApplication(
        '91',
      )).getOrElse(() => fail('detail'));
      expect(item.documents, hasLength(2));
      expect(item.documents.first.filename, 'passport.pdf');
      expect(item.documents.first.comment, 'Rescan');
      expect(item.documents.first.review, DocumentReview.rejected);
      expect(item.documents.last.filename, isEmpty);
      expect(item.documents.last.review, DocumentReview.originalRequired);
      include = false;
      expect((await repo.getApplication('91')).isLeft(), isTrue);
    },
  );

  test(
    'fees require ownership and keep only submitted stages for the requested application',
    () async {
      final repo = getIt<ApplicationsRepository>();
      expect((await repo.getFees('91')).isLeft(), isTrue);
      expect(http.requests, isEmpty);
      await signIn();
      const question = {
        'id': 301,
        'whitepage_id': 201,
        'type': 'payment',
        'price': '1500.20',
        'currency': 'AED',
        'paid_amount': 100,
        'remaining_balance': '1400.20',
        'partial_payment_status': 'partialy_paid',
      };
      final stage = {
        'id': 201,
        'application_id': 91,
        'application': {'id': 91},
        'is_payment': 1,
        'is_submitted_to_client': 1,
        'en_page_title': 'First payment',
        'ar_page_title': 'الدفعة الأولى',
        'due_date': '2026-08-31',
        'white_page_questions': [
          question,
          question,
          {...question, 'id': 302, 'whitepage_id': 202},
          {...question, 'id': 303, 'type': 'file'},
          {...question, 'id': 304, 'deleted_at': '2026-01-01'},
          {
            'id': 305,
            'whitepage_id': 201,
            'type': 'payment',
            'price': 75,
            'payment_status': 'success',
          },
        ],
      };
      final invalid = {...stage, 'en_page_title': 'Other fee'};
      var role = 'Admin';
      http.handler = (r) async => switch (r.path) {
        'profile' => profile(role),
        'applications' => json(owned),
        'payments' => json({
          'data': [
            {
              ...invalid,
              'application_id': 92,
              'application': {'id': 92},
            },
            {
              ...invalid,
              'application': {'id': 92},
            },
            {...invalid, 'is_payment': 0},
            {...invalid, 'is_submitted_to_client': 0},
            {
              ...invalid,
              'application': {'id': 91, 'deleted_at': '2026-01-01'},
            },
            stage,
          ],
        }),
        _ => fail('Unexpected path'),
      };
      expect((await repo.getFees('91')).isLeft(), isTrue);
      role = 'Client';
      expect((await repo.getFees('92')).isLeft(), isTrue);
      expect(http.requests.where((r) => r.path == 'payments'), isEmpty);
      final fees = (await repo.getFees('91')).getOrElse(() => fail('fees'));
      expect(fees, hasLength(2));
      expect(fees.first.title, 'First payment');
      expect(fees.first.arabicTitle, 'الدفعة الأولى');
      expect(fees.first.price, '1500.20');
      expect(fees.first.paid, '100');
      expect(fees.first.remaining, '1400.20');
      expect(fees.first.status, FeeStatus.partial);
      expect(fees.first.dueDate, DateTime(2026, 8, 31));
      expect(fees.last.status, FeeStatus.paid);
      expect(fees.last.currency, isNull);
      expect(fees.last.remaining, isNull);
      expect(
        http.requests.last.headers['Authorization'],
        'Bearer fixture-only',
      );
      expect(http.requests.every((r) => r.method == 'GET'), isTrue);
    },
  );
}
