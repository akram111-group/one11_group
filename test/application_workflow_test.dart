import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/applications/data/models/application_items.dart';
import 'package:one11_group/features/applications/domain/entities/application.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

const _app = {
  'id': 41,
  'app_main_id': 'TEST-0041',
  'status': 'underreview',
  'created_at': '2026-01-02T12:00:00Z',
  'comment': '<p>Checking paperwork</p>',
  'service': {'en_name': 'Test application', 'ar_name': 'طلب تجريبي'},
};
const _doc = {
  'id': 12,
  'application_id': 41,
  'status': 'approved',
  'document': r'private\folder\certificate.pdf?key=secret',
  'document_url': 'https://example.invalid/files?token=secret',
};
const _question = {
  'id': 77,
  'type': 'payment',
  'whitepage_id': 51,
  'price': '1200.50',
  'currency': 'aed',
  'paid_amount': '200.50',
  'remaining_balance': '1000.00',
  'partial_payment_status': 'partialy_paid',
  'session_id': 'private-session',
};
Map<String, dynamic> _stage(List<Object?> questions) => {
  'id': 51,
  'application_id': 41,
  'application': {'id': 41},
  'is_payment': '1',
  'is_submitted_to_client': 1,
  'en_page_title': 'First instalment',
  'ar_page_title': 'القسط الأول',
  'due_date': '2028-02-29',
  'white_page_questions': questions,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  group('Application document and fee contract', () {
    for (final entry in {
      'approved': DocumentReview.approved,
      'pending': DocumentReview.pending,
      'rejected': DocumentReview.rejected,
      'request original': DocumentReview.originalRequired,
      'other': DocumentReview.unknown,
    }.entries) {
      test('document review state ${entry.key}', () {
        final doc = applicationDocuments({
          'id': 41,
          'application_documents': [
            {
              ..._doc,
              'status': entry.key,
              'comment': '<p>Check copy</p><script>secret</script>',
            },
          ],
        }).single;
        expect(doc.review, entry.value);
        expect(doc.filename, 'certificate.pdf');
        expect(doc.comment, 'Check copy');
      });
    }
    test(
      'excludes deleted, duplicated, and other application documents and hides external links',
      () {
        final docs = applicationDocuments({
          'id': 41,
          'applicationDocuments': [
            _doc,
            _doc,
            {..._doc, 'id': 13, 'deleted_at': '2026-01-01'},
            {..._doc, 'id': 14, 'application_id': 42},
            {
              ..._doc,
              'id': 15,
              'document': 'https://example.invalid/private-file',
            },
            {..._doc, 'id': 16, 'iswetransfer': true},
          ],
        });
        expect(docs.map((d) => d.filename), ['certificate.pdf', '', '']);
      },
    );
    for (final (key, value, status) in [
      ('payment_status', 'success', FeeStatus.paid),
      ('payment_status', 'failed', FeeStatus.failed),
      ('partial_payment_status', 'fully_paid', FeeStatus.paid),
      ('partial_payment_status', 'partialy_paid', FeeStatus.partial),
      ('stage_element_status', 'pending_request', FeeStatus.pending),
      ('stage_element_status', 'underreview', FeeStatus.review),
      ('stage_element_status', 'unapprove', FeeStatus.rejected),
      ('stage_element_status', 'original_required', FeeStatus.originalRequired),
      ('stage_element_status', 'other', FeeStatus.unknown),
    ]) {
      test('fee state $key = $value', () {
        final fee = applicationFees({
          'data': [
            _stage([
              {'id': 1, 'type': 'payment', 'whitepage_id': 51, key: value},
            ]),
          ],
        }, 41).single;
        expect(fee.status, status);
        expect(fee.dueDate, DateTime(2028, 2, 29));
        expect(fee.paid, isNull);
        expect(fee.remaining, isNull);
      });
    }
    test(
      'invalid amount, unknown currency and invalid date are never guessed',
      () {
        final stage = _stage([
          {
            ..._question,
            'price': 'not-a-price',
            'currency': '',
            'remaining_balance': null,
          },
        ]);
        stage['due_date'] = '2026-02-30';
        final fee = applicationFees({
          'data': [stage],
        }, 41).single;
        expect(fee.currency, isNull);
        expect(fee.price, isNull);
        expect(fee.remaining, isNull);
        expect(fee.dueDate, isNull);
      },
    );
    test('empty 200 and malformed fee envelopes are distinct', () {
      for (final body in [
        null,
        '   ',
        {'data': []},
      ]) {
        expect(applicationFees(body, 41), isEmpty);
      }
      expect(() => applicationFees({'error': true}, 41), throwsFormatException);
      expect(
        () => applicationFees({
          'data': [
            _stage([null]),
          ],
        }, 41),
        throwsFormatException,
      );
    });
  });

  group('Client mobile workflow using the production repositories', () {
    late HomeFixtureAdapter adapter;
    late Future<ResponseBody> Function() fees;
    final json = HomeFixtureAdapter.json;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      adapter = HomeFixtureAdapter();
      fees = () async => json({
        'data': [
          _stage([_question]),
        ],
      });
      adapter.handler = (r) async {
        expect(r.method, 'GET');
        expect(r.headers['Authorization'], 'Bearer fixture-only');
        switch (r.path) {
          case 'profile':
            return json({
              'data': {
                'id': 3,
                'name': 'Test',
                'email': 'qa@example.invalid',
                'roles': [
                  {'name': 'Client'},
                ],
              },
            });
          case 'applications':
            return json({
              'data': [
                {
                  'id': 3,
                  'application_users': [
                    {'user_id': 3, 'application': _app},
                  ],
                },
              ],
            });
          case 'whitepages/41':
            return json({
              'data': {'id': 41, 'whitepages': []},
            });
          case 'applications/41':
            return json({
              'data': {
                ..._app,
                'application_documents': [
                  _doc,
                  {
                    ..._doc,
                    'id': 13,
                    'status': 'rejected',
                    'document': 'files/id.pdf',
                    'comment': '<b>Upload a clear copy</b>',
                  },
                  {
                    ..._doc,
                    'id': 14,
                    'status': 'request original',
                    'document': 'files/original.pdf',
                  },
                ],
              },
            });
          case 'payments':
            return fees();
          default:
            fail('Unexpected request to ${r.path}');
        }
      };
    });
    tearDown(resetInjection);

    Finder key(String value) => find.byKey(ValueKey(value));
    Future<void> tap(
      WidgetTester tester,
      String value, {
      bool settle = true,
    }) async {
      await tester.ensureVisible(key(value));
      await tester.pumpAndSettle();
      await tester.tap(key(value));
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
      }
    }

    Future<void> open(WidgetTester tester, {bool ar = false}) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = ar
          ? const Size(320, 568)
          : const Size(393, 852);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await pumpAuthApp(
        tester,
        route: const HomeRoute(children: [ApplicationsRoute()]),
        catalogueFixtures: false,
        language: ar ? LanguageEnum.arabic : LanguageEnum.english,
        theme: ar ? ThemeMode.dark : ThemeMode.light,
        afterInjection: () async {
          getIt<Dio>().httpClientAdapter = adapter;
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'fixture-only'),
          );
        },
      );
    }

    for (final ar in [false, true]) {
      testWidgets(
        'populated documents, review comments and partial fees (Arabic $ar)',
        (tester) async {
          await open(tester, ar: ar);
          await tap(tester, 'application-41');
          expect(find.text(ar ? 'التقدم' : 'Progress'), findsOneWidget);
          expect(find.text('Checking paperwork'), findsNothing);
          expect(
            find.text(
              ar
                  ? 'ستظهر تحديثات تقدم الطلب هنا عند توفرها.'
                  : 'Progress updates will appear here when available.',
            ),
            findsOneWidget,
          );
          expect(find.text('Passport uploaded'), findsNothing);
          await tap(tester, 'application-documents');
          expect(find.text('certificate.pdf'), findsOneWidget);
          expect(find.text('Upload a clear copy'), findsOneWidget);
          expect(find.text(ar ? 'مرفوض' : 'Rejected'), findsOneWidget);
          expect(
            find.text(ar ? 'مطلوب تقديم الأصل' : 'Original required'),
            findsOneWidget,
          );
          expect(find.textContaining('secret'), findsNothing);
          expect(find.textContaining('https://'), findsNothing);
          expect(adapter.requests.where((r) => r.path == 'payments'), isEmpty);
          await tap(tester, 'application-fees');
          expect(find.text('certificate.pdf'), findsNothing);
          expect(
            find.text(ar ? 'القسط الأول' : 'First instalment'),
            findsOneWidget,
          );
          expect(
            find.text(ar ? 'مدفوع جزئيًا' : 'Partially paid'),
            findsOneWidget,
          );
          for (final (label, amount) in [
            (ar ? 'قيمة الرسوم' : 'Fee amount', '1200.50'),
            (ar ? 'المبلغ المدفوع' : 'Amount paid', '200.50'),
            (ar ? 'الرصيد المتبقي' : 'Remaining balance', '1000.00'),
          ]) {
            final line = tester.widget<Text>(find.textContaining(label));
            final visible = line.data!
                .replaceAll(RegExp(r'[\u2066-\u2069]'), '')
                .trim();
            expect(visible.substring(label.length).trim(), '$amount AED');
          }
          expect(find.textContaining('private-session'), findsNothing);
          expect(key('payment-pay'), findsNothing);
          expect(key('payments-pdf'), findsNothing);
          expect(
            adapter.requests.where((r) => r.path == 'payments'),
            hasLength(1),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
    testWidgets('malformed fee data shows retry instead of zero charges', (
      tester,
    ) async {
      final valid = fees;
      fees = () async => json({'error': true});
      await open(tester);
      await tap(tester, 'application-41');
      await tap(tester, 'application-fees');
      expect(find.text('Try again'), findsOneWidget);
      expect(find.textContaining('No fees'), findsNothing);
      fees = valid;
      final retry = find.text('Try again');
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.text('First instalment'), findsOneWidget);
    });
    testWidgets('delayed fees disappear across sign-out', (tester) async {
      final deferred = Completer<ResponseBody>();
      fees = () => deferred.future;
      await open(tester);
      await tap(tester, 'application-41');
      await tap(tester, 'application-fees', settle: false);
      await tester.pump(const Duration(milliseconds: 350));
      expect(adapter.requests.last.path, 'payments');
      await getIt<AuthBloc>().signOut();
      await tester.pump();
      deferred.complete(
        json({
          'data': [
            _stage([_question]),
          ],
        }),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('1000.00'), findsNothing);
      expect(find.textContaining('TEST-0041'), findsNothing);
    });
    testWidgets('Start new application only opens the service catalogue', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, 'applications-start');
      expect(key('services-screen'), findsOneWidget);
      expect(adapter.requests.every((r) => r.method == 'GET'), isTrue);
    });
  });
}
