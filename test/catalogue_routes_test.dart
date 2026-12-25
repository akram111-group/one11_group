import 'package:auto_route/auto_route.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_applicant.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_programme.dart';
import 'package:one11_group/features/visa/presentation/widgets/visa_trip_dialog.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  late HomeFixtureAdapter adapter;
  final json = HomeFixtureAdapter.json;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    adapter = HomeFixtureAdapter();
  });
  tearDown(resetInjection);
  Future<void> open(
    WidgetTester tester,
    PageRouteInfo route, {
    bool client = false,
    LanguageEnum language = LanguageEnum.english,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 780);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAuthApp(
      tester,
      route: route,
      catalogueFixtures: false,
      language: language,
      afterInjection: () async {
        getIt<Dio>().httpClientAdapter = adapter;
        if (client) {
          await getIt<AuthCubit>().signIn(
            const SessionTokens(accessToken: 'test-only'),
          );
        }
      },
    );
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Visa requires itinerary confirmation before any provider call', (
    tester,
  ) async {
    adapter.handler = (r) async => json([
      {'name': 'India', 'alpha2Code': 'IN'},
      {'name': 'United Kingdom', 'alpha2Code': 'GB'},
    ]);
    await open(tester, VisaRoute());
    for (final (field, id) in [('passport', 'IN'), ('destination', 'GB')]) {
      await tap(tester, 'visa-$field');
      await tap(tester, 'visa-choice-$id');
    }
    await tap(tester, 'visa-check');
    expect(find.byType(VisaTripDialog), findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(adapter.requests.where((r) => r.method == 'POST'), isEmpty);
  });
  testWidgets('Household waits for an age and renders the returned quote', (
    tester,
  ) async {
    adapter.handler = (r) async => json([
      {
        'programm_id': 1,
        'en_type_name': 'Family cost',
        'cost': r'$10,000',
        'en_breakdown': ['<p>Includes fees</p>'],
      },
    ]);
    await open(
      tester,
      CalculatorHouseholdRoute(
        applicant: CalculatorApplicantDetails(
          programme: CalculatorProgramme(
            id: '1',
            name: 'Sample',
            currency: 'USD',
            image: Uri(),
          ),
          nationality: const CalculatorNationality('12', 'Example', 'Example'),
          age: 35,
        ),
      ),
    );
    await tap(tester, 'family-spouse-plus');
    await tap(tester, 'calculator-continue');
    expect(adapter.requests, isEmpty);
    await tester.enterText(find.byType(TextFormField), '31');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, 'calculator-continue');
    expect(find.text('Includes fees'), findsOneWidget);
    expect(adapter.requests.single.data['familyMembers'], [
      {'age': 31, 'relationship': 'spouse'},
    ]);
  });
  testWidgets(
    'Citizenship detail renders Arabic content without design metrics',
    (tester) async {
      adapter.handler = (r) async => json(
        r.path.startsWith('services/')
            ? {'id': 3, 'name': 'Citizenship'}
            : {
                'getFlags': [
                  {
                    'id': 92,
                    'service_id': 3,
                    'country_name': 'Example',
                    'intro': '<p>Hello</p>',
                    'ar_intro': '<p>معلومات البرنامج</p>',
                  },
                ],
              },
      );
      await open(
        tester,
        CitizenshipCountryRoute(countryId: '92'),
        language: LanguageEnum.arabic,
      );
      expect(find.text('معلومات البرنامج'), findsOneWidget);
    },
  );
  testWidgets('Property detail can show a listing with no photos or pricing', (
    tester,
  ) async {
    adapter.handler = (r) async => json({
      'success': true,
      'data': {
        'id': 2,
        'slug': 'example',
        'title_en': 'Sample home',
        'country': {'code': 'gr', 'name_en': 'Greece'},
      },
    });
    await open(tester, PropertyDetailRoute(propertyId: 'example'));
    expect(find.text('Sample home'), findsOneWidget);
    expect(find.byKey(const ValueKey('property-photos')), findsNothing);
  });
  const app = {
    'id': 91,
    'created_at': '2026-01-04T08:00:00Z',
    'app_sub_id': 'X123',
    'status': 'underreview',
    'service': {'en_name': 'Attestation'},
  };
  ResponseBody applicationResponse(RequestOptions r) => switch (r.path) {
    'profile' => json({
      'data': {
        'id': 1,
        'name': 'Tester',
        'email': 'test@example.org',
        'roles': [
          {'name': 'Client'},
        ],
      },
    }),
    'applications' => json({
      'data': [
        {
          'id': 1,
          'applicationUsers': [
            {'application': app},
          ],
        },
      ],
    }),
    _ => json({}),
  };
  testWidgets('My Applications displays reference and navigates by API id', (
    tester,
  ) async {
    adapter.handler = (r) async => switch (r.path) {
      'whitepages/91' => json({
        'data': {'id': 91, 'whitepages': []},
      }),
      'applications/91' => json({
        'data': {
          ...app,
          'application_documents': [
            {
              'id': 11,
              'application_id': 91,
              'document': 'files/test.pdf',
              'status': 'approved',
            },
          ],
        },
      }),
      'payments' => json({
        'data': [
          {
            'id': 3,
            'application_id': 91,
            'application': {'id': 91},
            'is_payment': true,
            'is_submitted_to_client': 1,
            'en_page_title': 'First payment',
            'white_page_questions': [
              {
                'id': 5,
                'whitepage_id': 3,
                'type': 'payment',
                'price': '299.50',
                'currency': 'AED',
                'stage_element_status': 'pending_request',
              },
            ],
          },
        ],
      }),
      _ => applicationResponse(r),
    };
    await open(
      tester,
      const HomeRoute(children: [ApplicationsRoute()]),
      client: true,
    );
    expect(find.text('X123'), findsOneWidget);
    await tap(tester, 'application-91');
    expect(adapter.requests.map((r) => r.path), contains('applications/91'));
    // The detail header and the reference row both display the public id.
    expect(find.text('X123'), findsNWidgets(2));
    await tap(tester, 'application-documents');
    expect(find.text('test.pdf'), findsOneWidget);
    expect(find.text('Approved'), findsOneWidget);
    expect(adapter.requests.where((r) => r.path == 'payments'), isEmpty);
    await tap(tester, 'application-fees');
    expect(find.text('test.pdf'), findsNothing);
    expect(find.text('First payment'), findsOneWidget);
    expect(find.textContaining('299.50 AED'), findsOneWidget);
    expect(find.textContaining('Remaining balance'), findsNothing);
    expect(adapter.requests.where((r) => r.path == 'payments'), hasLength(1));
    await tap(tester, 'application-fees');
    expect(find.text('First payment'), findsNothing);
  });

  testWidgets(
    'Arabic documents and fees show empty states and retry a failed read',
    (tester) async {
      var attempts = 0;
      adapter.handler = (r) async => switch (r.path) {
        'whitepages/91' => json({
          'data': {'id': 91, 'whitepages': []},
        }),
        'applications/91' => json({'data': app}),
        'payments' =>
          ++attempts == 1 ? json({}, status: 403) : json({'data': []}),
        _ => applicationResponse(r),
      };
      await open(
        tester,
        const HomeRoute(children: [ApplicationsRoute()]),
        client: true,
        language: LanguageEnum.arabic,
      );
      await tap(tester, 'application-91');
      await tap(tester, 'application-documents');
      expect(find.text('لا توجد مستندات مدرجة لهذا الطلب.'), findsOneWidget);
      await tap(tester, 'application-fees');
      final retry = find.text('حاول مرة أخرى');
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(attempts, 2);
      expect(find.text('لا توجد رسوم مدرجة لهذا الطلب.'), findsOneWidget);
      await getIt<AuthCubit>().signOut();
      await tester.pumpAndSettle();
      expect(find.text('X123'), findsNothing);
    },
  );
}
