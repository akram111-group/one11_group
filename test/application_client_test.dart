import 'dart:async';
import 'dart:typed_data';
import 'package:auto_route/auto_route.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/media_picker_utils.dart';
import 'package:one11_group/features/applications/data/models/application_progress.dart';
import 'package:one11_group/features/applications/data/models/family_member_draft.dart';
import 'package:one11_group/features/applications/data/repositories/application_files.dart';
import 'package:one11_group/features/applications/data/repositories/application_task_answers.dart';
import 'package:one11_group/features/applications/data/repositories/application_intake_repository.dart';
import 'package:one11_group/features/applications/domain/entities/application.dart';
import 'package:one11_group/features/applications/domain/entities/application_intake.dart';
import 'package:one11_group/features/applications/domain/repositories/applications_repository.dart';
import 'package:one11_group/features/services/domain/entities/service_detail.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/features/appointments/data/services/appointments_clock.dart';
import '../integration_test/fixtures/appointments_fixture.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

final _pdf = Uint8List.fromList(
  '%PDF-1.7\nMock application attachment\n%%EOF'.codeUnits,
);

class _Picker implements ApplicationFilePicker {
  @override
  MediaPickerUtils get picker => throw UnimplementedError();
  ApplicationFile? saved;
  @override
  Future<ApplicationFile?> pick() async => ApplicationFile('test.pdf', _pdf);
  @override
  Future<bool> save(ApplicationFile file) async {
    saved = file;
    return true;
  }
}

const _app = {
  'id': 41,
  'app_main_id': 'DEV-41',
  'status': 'pending',
  'created_at': '2026-01-04T00:00:00Z',
  'service': {'en_name': 'Example'},
};
const _doc = {
  'id': 5,
  'application_id': 41,
  'status': 'rejected',
  'document': 'files/example.pdf',
};
const _question = {
  'id': 6,
  'whitepage_id': 3,
  'type': 'uploadfile',
  'element_no': 1,
  'stage_element_status': 'pending',
  'stage_element_answer': 0,
  'en_question_text': 'Identity proof',
  'ar_question_text': 'إثبات الهوية',
};
Map<String, dynamic> _stage(int id, int n) => {
  'id': id,
  'application_id': 41,
  'stage_no': n,
  'is_submitted_to_client': 1,
  'en_page_title': 'Review $n',
  'ar_page_title': 'مراجعة $n',
  'white_page_questions': [
    {
      ..._question,
      'whitepage_id': id,
      'id': id * 2,
      'stage_element_status': id == 3 ? 'pending' : 'approved',
    },
  ],
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  late HomeFixtureAdapter api;
  late _Picker picker;
  late List<Map<String, dynamic>> stages;
  late List<Map<String, Object>> documents;
  late String role;
  late Future<ResponseBody> Function(RequestOptions) post;
  final json = HomeFixtureAdapter.json;
  Iterable<RequestOptions> writes() =>
      api.requests.where((r) => r.method != 'GET');
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    role = 'Client';
    stages = [_stage(3, 2), _stage(9, 1)];
    documents = [_doc];
    picker = _Picker();
    api = HomeFixtureAdapter();
    post = (r) async => switch (r.path) {
      'service-form' => json({'success': true, 'app_main_id': 'TEST-1234'}),
      'submit-answer/3' => json({'message': 'Saved', 'data': null}),
      'applications/change-document-status/5' => json({
        'message': 'Updated',
        'data': _doc,
      }),
      _ => fail('Unexpected submission'),
    };
    api.handler = (r) async {
      if (r.method == 'POST') {
        expect(r.headers['Authorization'], 'Bearer test-only');
        expect(r.followRedirects, isFalse);
        return post(r);
      }
      expect(r.method, 'GET');
      switch (r.path) {
        case 'profile':
          return json({
            'data': {
              'id': 11,
              'name': 'Test',
              'lastName': 'User',
              'areaCode': '971',
              'mobile': '500000000',
              'dob': '1990-02-01',
              'email': 'test@example.invalid',
              'roles': [
                {'name': role},
              ],
            },
          });
        case 'applications':
          return json({
            'data': [
              {
                'id': 11,
                'applicationUsers': [
                  {'user_id': 11, 'application': _app},
                ],
              },
            ],
          });
        case 'applications/41':
          return json({
            'data': {..._app, 'application_documents': documents},
          });
        case 'whitepages/41':
          return json({
            'data': {'id': 41, 'whitepages': stages},
          });
        case 'download-file':
          expect(r.headers['Authorization'], isNull);
          expect(r.queryParameters, {'file': 'files/example.pdf'});
          return ResponseBody.fromBytes(
            _pdf,
            200,
            headers: {
              'content-type': ['application/pdf'],
            },
          );
        case 'services/visa-application':
        case 'services/document-attestation':
          return json({
            'id': r.path.endsWith('visa-application') ? 42 : 6,
            'name': 'Service',
            'intro': 'Overview',
          });
        case 'program-calculator/nationality':
          return json([
            {'name': 'Canada', 'nationality': 'Canadian'},
          ]);
        case 'get-flag/42':
          return json({
            'getFlags': [
              {'id': 99, 'country_name': 'Test destination', 'service_id': 42},
            ],
          });
        case 'get-flag-data/visa-application/99':
          return json({
            'flag': {'id': 99, 'service_id': 42, 'form1_id': 17},
            'questionnaire': {
              'id': 17,
              'en_qust2': 'Reason for visit',
              'ar_qust2': 'سبب الزيارة',
            },
          });
        default:
          fail('Unexpected request: ${r.path}');
      }
    };
  });
  tearDown(resetInjection);
  Future<void> install() async {
    getIt<Dio>().httpClientAdapter = api;
    await getIt.unregister<AppointmentsClock>();
    getIt.registerSingleton<AppointmentsClock>(
      AppointmentsFixtureClock()..date = DateTime.utc(2031, 6, 1),
    );
    await getIt.unregister<ApplicationFilePicker>();
    getIt.registerSingleton<ApplicationFilePicker>(picker);
    await getIt<AuthCubit>().signIn(
      const SessionTokens(accessToken: 'test-only'),
    );
  }

  Future<void> prepare() async {
    await configureInjection('dev');
    await install();
  }

  test(
    'timeline orders submitted stages and excludes unrelated, hidden, and financial records',
    () {
      final list = applicationProgress({
        'data': {
          'id': 41,
          'whitepages': [
            ...stages,
            {..._stage(4, 3), 'is_submitted_to_client': 0},
            {..._stage(5, 4), 'application_id': 55},
            {..._stage(6, 5), 'is_payment': 1},
            {..._stage(7, 6), 'is_invoice': true},
            {..._stage(8, 7), 'deleted_at': '2026-01-01'},
          ],
        },
      }, 41);
      expect(list.map((s) => s.number), [1, 2]);
      expect(list.first.state, ApplicationStageState.completed);
      expect(list.last.tasks.single.acceptsFile, isTrue);
      expect(
        () => applicationProgress({
          'data': {'id': 55, 'whitepages': stages},
        }, 41),
        throwsFormatException,
      );
    },
  );
  test(
    'documents use freshly verified storage paths and never forward authorization',
    () async {
      await prepare();
      final record = (await getIt<ApplicationsRepository>().getApplication(
        '41',
      )).getOrElse(() => fail('detail'));
      final files = getIt<ApplicationFiles>();
      final doc = record.documents.single;
      final file = (await files.download(
        '41',
        doc,
      )).getOrElse(() => fail('download'));
      expect(file.bytes, _pdf);
      documents = [
        {..._doc, 'document': 'files/another.pdf'},
      ];
      expect((await files.download('41', doc)).isLeft(), isTrue);
      expect(
        (await files.upload(
          '41',
          ApplicationFile('test.pdf', _pdf),
          document: doc,
        )).isLeft(),
        isTrue,
      );
      expect(
        api.requests.where((r) => r.path == 'download-file'),
        hasLength(1),
      );
      expect(writes(), isEmpty);
    },
  );
  test(
    'foreign and withdrawn requests and expired sessions never upload',
    () async {
      await prepare();
      final repo = getIt<ApplicationsRepository>();
      final task = (await repo.getApplication(
        '41',
      )).getOrElse(() => fail('get')).stages.last.tasks.single;
      final files = getIt<ApplicationFiles>();
      final pdf = ApplicationFile('sample.pdf', _pdf);
      expect((await files.upload('42', pdf, task: task)).isLeft(), isTrue);
      stages = [];
      expect((await files.upload('41', pdf, task: task)).isLeft(), isTrue);
      await getIt<AuthCubit>().signOut();
      expect((await files.upload('41', pdf, task: task)).isLeft(), isTrue);
      expect(writes(), isEmpty);
    },
  );
  test('file validation rejects wrong content and oversized streams', () async {
    expect(ApplicationFile('test.png', _pdf).valid, isFalse);
    expect(ApplicationFile('../test.pdf', _pdf).valid, isFalse);
    expect(ApplicationFile('test.pdf', _pdf).valid, isTrue);
    await expectLater(
      ApplicationFile.read(Stream.value(Uint8List(ApplicationFile.limit + 1))),
      throwsFormatException,
    );
  });
  test(
    'non-client cannot open a submission or load application documents',
    () async {
      await prepare();
      role = 'Admin';
      expect(
        (await getIt<ApplicationIntakeRepository>().load(
          PublicService.attestation,
        )).isLeft(),
        isTrue,
      );
      expect(
        (await getIt<ApplicationsRepository>().getApplication('41')).isLeft(),
        isTrue,
      );
      expect(api.requests.every((r) => r.path == 'profile'), isTrue);
    },
  );
  test(
    'only explicit validation errors allow correction, no repeat after ambiguous response',
    () async {
      await prepare();
      final intake = getIt<ApplicationIntakeRepository>();
      final options = (await intake.load(
        PublicService.attestation,
      )).getOrElse(() => fail('load'));
      final draft = ApplicationDraft(
        options: options,
        first: 'Test',
        last: 'User',
        nationality: 'Canadian',
        residence: 'Canada',
        attestationType: 'Government',
        package: 'SinglePackage',
      );
      final files = [ApplicationFile('example.pdf', _pdf)];
      post = (_) async => json({
        'errors': {
          'firstName': ['Invalid'],
        },
      }, status: 422);
      expect((await intake.submit(draft, files)).isLeft(), isTrue);
      expect(intake.checkBeforeRetry, isFalse);
      final pending = Completer<ResponseBody>();
      post = (_) => pending.future;
      final call = intake.submit(draft, files);
      expect((await intake.submit(draft, files)).isLeft(), isTrue);
      pending.complete(json({'success': true}));
      expect((await call).isLeft(), isTrue);
      expect(intake.checkBeforeRetry, isTrue);
      expect((await intake.submit(draft, files)).isLeft(), isTrue);
      expect(writes(), hasLength(2));
    },
  );

  Finder key(String k) => find.byKey(ValueKey(k));
  Future<void> tap(WidgetTester tester, String name) async {
    final finder = key(name);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester,
    PageRouteInfo route, {
    bool ar = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = ar ? const Size(320, 568) : const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAuthApp(
      tester,
      route: route,
      language: ar ? LanguageEnum.arabic : LanguageEnum.english,
      catalogueFixtures: false,
      afterInjection: install,
    );
  }

  void withQuestions(List<Map<String, dynamic>> questions) {
    stages = [
      {..._stage(3, 1), 'white_page_questions': questions},
    ];
  }

  final input = {
    ..._question,
    'type': 'input',
    'en_question_text': 'What is the purpose of your visit?',
    'ar_question_text': 'ما الغرض من زيارتك؟',
  };
  final appointment = {
    ..._question,
    'type': 'appointment',
    'en_question_text': 'Choose a meeting time',
    'ar_question_text': 'اختر موعد الاجتماع',
    'appointment_type': 'virtual',
    'optional_date_1': '2031-06-02',
    'optional_time_1': '10:00:00',
    'optional_date_2': '2031-06-03',
    'optional_time_2': '14:30',
    'optional_date_3': '2020-05-01',
    'optional_time_3': '11:00',
  };
  const saved = {'message': 'Successfully saved your answers!', 'data': null};
  Future<ApplicationTask> currentTask() async =>
      (await getIt<ApplicationsRepository>().getApplication('41'))
          .getOrElse(() => fail('Application unavailable'))
          .stages
          .single
          .tasks
          .single;

  test(
    'only visible unanswered inputs and rejected questions can be answered',
    () async {
      await prepare();
      withQuestions([
        input,
        {...input, 'id': 7, 'type': 'text'},
        {...input, 'id': 8, 'stage_element_answer': 1},
        {...input, 'id': 9, 'stage_element_status': 'approved'},
        {
          ...input,
          'id': 10,
          'stage_element_answer': 1,
          'stage_element_status': 'unapprove',
        },
        {...input, 'id': 11, 'type': 'select'},
        {...input, 'id': 12, 'stage_element_answer': null},
        {...input, 'id': 13, 'type': 'passport'},
        {...input, 'id': 14, 'whitepage_id': 555},
      ]);
      final app = (await getIt<ApplicationsRepository>().getApplication(
        '41',
      )).getOrElse(() => fail('No application'));
      final tasks = app.stages.single.tasks;
      expect(tasks.where((t) => t.canRespond).map((t) => t.id), [6, 10]);
      expect(tasks.any((t) => t.id == 14), isFalse);
    },
  );

  test(
    'only matched, valid future UAE times are accepted for a task',
    () async {
      await prepare();
      final answers = getIt<ApplicationTaskAnswers>();
      withQuestions([appointment]);
      final task = await currentTask();
      expect(answers.available(task), [
        DateTime.utc(2031, 6, 2, 10),
        DateTime.utc(2031, 6, 3, 14, 30),
      ]);
      for (final time in [
        null,
        DateTime.utc(2020, 5, 1, 11),
        DateTime.utc(2031, 6, 2, 14, 30),
      ]) {
        expect(
          await answers.submit('41', task, slot: time),
          AnswerResult.invalid,
        );
      }
      for (final overrides in [
        {'optional_date_1': '2031-02-29', 'optional_time_2': '24:03'},
        {'optional_time_1': '', 'optional_date_2': ''},
        {'appointment_type': 'unsupported'},
        {'appointment_type': 'physical', 'appointment_location': ''},
      ]) {
        withQuestions([
          {...appointment, ...overrides},
        ]);
        expect(answers.available(await currentTask()), isEmpty);
      }
      expect(writes(), isEmpty);
    },
  );

  test(
    'withdrawn time, changed question, lost ownership and logout prevent writes',
    () async {
      await prepare();
      final answers = getIt<ApplicationTaskAnswers>();
      withQuestions([appointment]);
      final task = await currentTask();
      final slot = DateTime.utc(2031, 6, 2, 10);
      for (final overrides in [
        {'optional_time_1': '12:00'},
        {'en_question_text': 'Different question'},
        {'stage_element_answer': 1},
        {
          'appointment_type': 'physical',
          'appointment_location': 'Dubai office',
        },
        {'whitepage_id': 9},
        {'type': 'input'},
      ]) {
        withQuestions([
          {...appointment, ...overrides},
        ]);
        expect(
          await answers.submit('41', task, slot: slot),
          AnswerResult.changed,
        );
      }
      withQuestions([appointment]);
      expect(
        await answers.submit('55', task, slot: slot),
        AnswerResult.unavailable,
      );
      role = 'Admin';
      expect(
        await answers.submit('41', task, slot: slot),
        AnswerResult.unavailable,
      );
      await getIt<AuthCubit>().signOut();
      expect(
        await answers.submit('41', task, slot: slot),
        AnswerResult.changed,
      );
      expect(writes(), isEmpty);
    },
  );

  test(
    'office request sends the reviewed location and blocks double sends and uncertain retries',
    () async {
      await prepare();
      withQuestions([
        {
          ...appointment,
          'appointment_type': 'physical',
          'appointment_location': 'Dubai office',
        },
      ]);
      final task = await currentTask();
      final answers = getIt<ApplicationTaskAnswers>();
      final slot = DateTime.utc(2031, 6, 3, 14, 30);
      final gate = Completer<ResponseBody>();
      post = (_) => gate.future;
      final first = answers.submit('41', task, slot: slot);
      expect(
        await answers.submit('41', task, slot: slot),
        AnswerResult.changed,
      );
      gate.complete(json({'message': 'Unexpected'}));
      expect(await first, AnswerResult.uncertain);
      expect(
        await answers.submit('41', task, slot: slot),
        AnswerResult.changed,
      );
      expect(Map.fromEntries((writes().single.data as FormData).fields), {
        'whitepagequestion_ids[0]': '6',
        'answer[0]': 'physical',
        'address[0]': 'Dubai office',
        'date[0]': '2031-06-03',
        'time[0]': '14:30',
      });
    },
  );

  test('time that has just elapsed in the UAE cannot be sent', () async {
    await prepare();
    withQuestions([appointment]);
    final task = await currentTask();
    final answers = getIt<ApplicationTaskAnswers>();
    final first = answers.available(task).first;
    (getIt<AppointmentsClock>() as AppointmentsFixtureClock).date =
        DateTime.utc(2031, 6, 2, 6);
    expect(await answers.submit('41', task, slot: first), AnswerResult.invalid);
    expect(answers.available(task), [DateTime.utc(2031, 6, 3, 14, 30)]);
    expect(writes(), isEmpty);
  });

  test(
    'a rejected answer can be corrected after validation, then locks on success',
    () async {
      await prepare();
      withQuestions([
        {
          ...input,
          'stage_element_answer': 1,
          'stage_element_status': 'unapprove',
        },
      ]);
      final task = await currentTask();
      final answers = getIt<ApplicationTaskAnswers>();
      expect(
        await answers.submit('41', task, text: '  '),
        AnswerResult.invalid,
      );
      expect(writes(), isEmpty);
      post = (_) async => json({
        'errors': {
          'answer.0': ['Invalid'],
        },
      }, status: 422);
      expect(
        await answers.submit('41', task, text: 'First'),
        AnswerResult.invalid,
      );
      expect(answers.previous('41', task), isNull);
      post = (_) async => json(saved);
      expect(
        await answers.submit('41', task, text: 'Updated'),
        AnswerResult.saved,
      );
      expect(
        await answers.submit('41', task, text: 'Duplicate'),
        AnswerResult.changed,
      );
      expect(writes(), hasLength(2));
    },
  );

  testWidgets(
    'withdrawn appointment refreshes without submitting or replacing it',
    (tester) async {
      withQuestions([appointment]);
      await open(tester, const HomeRoute(children: [ApplicationsRoute()]));
      await tap(tester, 'application-41');
      await tap(tester, 'task-respond-3-6');
      await tap(tester, 'task-slot-2031-06-02T10:00:00.000Z');
      await tap(tester, 'task-review');
      withQuestions([
        {...appointment, 'optional_time_1': '', 'optional_time_2': ''},
      ]);
      await tap(tester, 'task-send');
      expect(writes(), isEmpty);
      expect(key('task-respond-3-6'), findsNothing);
      expect(
        find.text('No upcoming times available. Pull down to refresh.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'text task validates, edits, sends once and refreshes the timeline',
    (tester) async {
      withQuestions([input]);
      post = (_) async {
        withQuestions([
          {
            ...input,
            'stage_element_answer': 1,
            'stage_element_status': 'approved',
          },
        ]);
        return json(saved);
      };
      await open(tester, const HomeRoute(children: [ApplicationsRoute()]));
      await tap(tester, 'application-41');
      await tap(tester, 'task-respond-3-6');
      await tester.enterText(key('task-text'), '  ');
      await tap(tester, 'task-review');
      expect(find.text('Enter your answer first.'), findsOneWidget);
      await tester.enterText(key('task-text'), 'Visiting');
      await tap(tester, 'task-review');
      await tap(tester, 'task-edit');
      expect(find.text('Visiting'), findsOneWidget);
      await tester.enterText(key('task-text'), ' Visiting family ');
      await tap(tester, 'task-review');
      expect(find.text('Visiting family'), findsOneWidget);
      expect(writes(), isEmpty);
      await tester.tap(key('task-send'));
      await tester.tap(key('task-send'));
      await tester.pumpAndSettle();
      expect(writes().single.path, 'submit-answer/3');
      expect(Map.fromEntries((writes().single.data as FormData).fields), {
        'whitepagequestion_ids[0]': '6',
        'answer[0]': 'Visiting family',
        'address[0]': '',
        'date[0]': '',
        'time[0]': '',
      });
      expect(api.requests.last.path, 'whitepages/41');
      expect(key('task-respond-3-6'), findsNothing);
      expect(find.text('Approved'), findsWidgets);
    },
  );

  testWidgets('validation preserves the draft and signing out hides it', (
    tester,
  ) async {
    withQuestions([input]);
    post = (_) async => json({
      'errors': {
        'answer.0': ['Private error'],
      },
    }, status: 422);
    await open(tester, const HomeRoute(children: [ApplicationsRoute()]));
    await tap(tester, 'application-41');
    await tap(tester, 'task-respond-3-6');
    await tester.enterText(key('task-text'), 'Private draft');
    await tap(tester, 'task-review');
    await tap(tester, 'task-send');
    expect(find.text('Private draft'), findsOneWidget);
    expect(find.text('Private error'), findsNothing);
    expect(key('task-review'), findsOneWidget);
    await getIt<AuthCubit>().signOut();
    await tester.pumpAndSettle();
    expect(find.text('Private draft'), findsNothing);
    expect(key('task-review'), findsNothing);
    expect(writes(), hasLength(1));
  });

  for (final ar in [false, true]) {
    testWidgets(
      'appointment task reviews one offered time and sends only on confirmation (Arabic $ar)',
      (tester) async {
        withQuestions([appointment]);
        post = (_) async => json(saved);
        await open(
          tester,
          const HomeRoute(children: [ApplicationsRoute()]),
          ar: ar,
        );
        await tap(tester, 'application-41');
        await tap(tester, 'task-respond-3-6');
        expect(find.byType(RadioListTile<DateTime>), findsNWidgets(2));
        await tap(tester, 'task-review');
        expect(key('task-send'), findsNothing);
        await tap(tester, 'task-slot-2031-06-02T10:00:00.000Z');
        await tap(tester, 'task-review');
        await tap(tester, 'task-edit');
        await tap(tester, 'task-slot-2031-06-03T14:30:00.000Z');
        await tap(tester, 'task-review');
        expect(writes(), isEmpty);
        await tap(tester, 'task-send');
        expect(writes().single.path, 'submit-answer/3');
        expect(Map.fromEntries((writes().single.data as FormData).fields), {
          'whitepagequestion_ids[0]': '6',
          'answer[0]': 'virtual',
          'address[0]': '',
          'date[0]': '2031-06-03',
          'time[0]': '14:30',
        });
        expect(key('task-respond-3-6'), findsNothing);
        expect(api.requests.last.path, 'whitepages/41');
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'timeline, download, replacement and requested file with explicit confirmation',
    (tester) async {
      await open(tester, const HomeRoute(children: [ApplicationsRoute()]));
      await tap(tester, 'application-41');
      expect(find.text('Review 1'), findsOneWidget);
      expect(find.text('Review 2'), findsOneWidget);
      await tap(tester, 'application-documents');
      await tap(tester, 'application-download-5');
      expect(picker.saved?.bytes, _pdf);
      // The saved-file notification temporarily covers the next action.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, 'application-replace-5');
      expect(writes(), isEmpty);
      await tap(tester, 'document-confirm');
      expect(writes().single.path, 'applications/change-document-status/5');
      expect((writes().single.data as FormData).files.single.key, 'document');
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, 'application-upload-6');
      await tap(tester, 'document-confirm');
      expect(writes().last.path, 'submit-answer/3');
      final form = writes().last.data as FormData;
      expect(Map.fromEntries(form.fields), {'whitepagequestion_ids[0]': '6'});
      expect(form.files.single.key, 'answer[0][0]');
      expect(tester.takeException(), isNull);
    },
  );

  Future<void> familyForm(
    WidgetTester tester, {
    required bool visa,
    bool ar = false,
  }) async {
    await open(
      tester,
      ServiceDetailRoute(
        slug: visa ? 'visa-application' : 'document-attestation',
      ),
      ar: ar,
    );
    await tap(tester, 'service-start-application');
    await tap(tester, 'intake-family-true');
    await tap(tester, 'intake-nationality');
    await tap(tester, 'intake-choice-Canadian');
    await tap(tester, 'intake-residence');
    await tap(tester, 'intake-choice-Canada');
    if (visa) {
      await tap(tester, 'intake-destination');
      await tap(tester, 'intake-choice-99');
      await tester.enterText(key('intake-answer-99-2'), 'Visit');
    } else {
      await tap(tester, 'intake-type');
      await tap(tester, 'intake-choice-Government');
      await tap(tester, 'intake-add-file');
      expect(key('intake-package'), findsNothing);
    }
  }

  test(
    'family Visa sends the documented spouse and child fields, excluding the primary applicant from the count',
    () async {
      await prepare();
      final repo = getIt<ApplicationIntakeRepository>();
      final options = (await repo.load(
        PublicService.visaApplication,
      )).getOrElse(() => fail('load'));
      await repo.questions(99);
      final draft = ApplicationDraft(
        options: options,
        first: 'Primary',
        last: 'Applicant',
        nationality: 'Canadian',
        residence: 'Canada',
        birth: DateTime(1990, 1, 31),
        destination: 99,
        answers: {2: 'Visit'},
      );
      final spouse = FamilyMemberDraft(
        relationship: FamilyRelationship.spouse,
        first: 'Alex',
        last: 'Applicant',
        birth: DateTime(1992, 2, 10),
      );
      final child = FamilyMemberDraft(
        relationship: FamilyRelationship.child,
        gender: ChildGender.male,
        first: 'Lee',
        last: 'Applicant',
        birth: DateTime(2015, 5, 20),
      );
      for (final family in <List<FamilyMemberDraft>>[
        [],
        [
          FamilyMemberDraft(
            relationship: FamilyRelationship.child,
            first: 'Lee',
            last: 'Applicant',
            birth: DateTime(2015, 5, 20),
          ),
        ],
        [
          FamilyMemberDraft(
            relationship: FamilyRelationship.parents,
            first: 'Future',
            last: 'Applicant',
            birth: DateTime.now().add(const Duration(days: 2)),
          ),
        ],
        [
          FamilyMemberDraft(
            relationship: FamilyRelationship.spouse,
            first: ' ',
            last: 'Applicant',
            birth: DateTime(1988),
          ),
        ],
        [
          FamilyMemberDraft(
            relationship: FamilyRelationship.spouse,
            gender: ChildGender.male,
            first: 'Alex',
            last: 'Applicant',
            birth: DateTime(1992),
          ),
        ],
      ]) {
        expect((await repo.submit(draft, [], family: family)).isLeft(), isTrue);
      }
      expect(writes(), isEmpty);
      expect(
        (await repo.submit(draft, [], family: [spouse, child])).isRight(),
        isTrue,
      );
      final form = writes().single.data as FormData;
      final values = Map.fromEntries(form.fields);
      expect(values['numFamilyMembers'], '2');
      expect(values['documentType'], 'family');
      expect(values['app_type'], 'family');
      expect(values['familyMember0firstName'], 'Alex');
      expect(values['familyMember0relationship'], 'spouse');
      expect(values['familyMember0gender'], '');
      expect(values['familyMember0DOB'], '1992-02-10');
      expect(values['familyMember1lastName'], 'Applicant');
      expect(values['familyMember1relationship'], 'child');
      expect(values['familyMember1gender'], 'male');
      expect(values['familyMember1DOB'], '2015-05-20');
      expect(values['answer2'], 'Visit');
      expect(form.files, isEmpty);
    },
  );

  test(
    'family Attestation checks all attachments, links and package before posting',
    () async {
      await prepare();
      final repo = getIt<ApplicationIntakeRepository>();
      final options = (await repo.load(
        PublicService.attestation,
      )).getOrElse(() => fail('load'));
      ApplicationDraft draft(String package) => ApplicationDraft(
        options: options,
        first: 'Test',
        last: 'Applicant',
        nationality: 'Canadian',
        residence: 'Canada',
        attestationType: 'Government',
        package: package,
      );
      final primary = ApplicationFile('main.pdf', _pdf);
      final member = FamilyMemberDraft(
        relationship: FamilyRelationship.spouse,
        files: [ApplicationFile('a.pdf', _pdf), ApplicationFile('b.pdf', _pdf)],
      );
      for (final link in [
        '',
        'http://we.tl/x',
        'https://we.tl.example.org/x',
        'https://other@we.tl/x',
        'https://we.tl/',
        'file:///test',
      ]) {
        final bad = FamilyMemberDraft(
          relationship: FamilyRelationship.parents,
          link: link,
        );
        expect(
          (await repo.submit(
            draft('FamilyPackage'),
            [primary],
            family: [bad],
          )).isLeft(),
          isTrue,
        );
      }
      final bytes = Uint8List(ApplicationFile.limit)
        ..setRange(0, _pdf.length, _pdf);
      final large = FamilyMemberDraft(
        relationship: FamilyRelationship.sibling,
        files: [
          for (var i = 0; i < 3; i++) ApplicationFile('file$i.pdf', bytes),
        ],
      );
      expect(
        (await repo.submit(
          draft('FamilyPackage'),
          [primary],
          family: [large],
        )).isLeft(),
        isTrue,
      );
      expect(
        (await repo.submit(draft('FamilyPackage'), [primary])).isLeft(),
        isTrue,
      );
      expect(
        (await repo.submit(
          draft('SinglePackage'),
          [primary],
          family: [member],
        )).isLeft(),
        isTrue,
      );
      expect(writes(), isEmpty);
      expect(
        (await repo.submit(
          draft('FamilyPackage'),
          [primary],
          family: [member],
        )).isRight(),
        isTrue,
      );
      final form = writes().single.data as FormData;
      expect(
        Map.fromEntries(
          form.files.map((e) => MapEntry(e.key, e.value.filename)),
        ),
        {
          'files0': 'main.pdf',
          'familyMember0files0': 'a.pdf',
          'familyMember0files1': 'b.pdf',
        },
      );
    },
  );

  testWidgets(
    'family drafts isolate cancelled edits and hide member data at sign-out',
    (tester) async {
      await familyForm(tester, visa: false);
      await tap(tester, 'intake-add-member');
      await tap(tester, 'member-relation-parents');
      await tester.enterText(key('member-link'), 'https://we.tl/t-draft');
      await tap(tester, 'member-save');
      await tap(tester, 'member-edit-0');
      await tester.enterText(key('member-link'), 'https://we.tl/t-edited');
      await tester.tap(find.byType(CloseButton).last);
      await tester.pumpAndSettle();
      expect(find.text('https://we.tl/t-draft'), findsOneWidget);
      expect(find.text('https://we.tl/t-edited'), findsNothing);
      await tap(tester, 'member-edit-0');
      await getIt<AuthCubit>().signOut();
      await tester.pumpAndSettle();
      expect(find.text('https://we.tl/t-draft'), findsNothing);
      expect(key('member-save'), findsNothing);
      expect(writes(), isEmpty);
    },
  );

  testWidgets(
    'family Visa reviews the member and preserves edits before submitting',
    (tester) async {
      await familyForm(tester, visa: true);
      await tap(tester, 'intake-review');
      expect(key('intake-submit'), findsNothing);
      await tap(tester, 'intake-add-member');
      await tap(tester, 'member-relation-child');
      await tap(tester, 'member-save');
      expect(key('member-save'), findsOneWidget);
      await tap(tester, 'member-gender-female');
      expect(
        find.text('Complete the details for this family member.'),
        findsNothing,
      );
      await tester.enterText(key('member-first'), 'Sam');
      await tester.enterText(key('member-last'), 'Applicant');
      await tap(tester, 'member-birth');
      final picker = find.byType(DatePickerDialog);
      final l = MaterialLocalizations.of(tester.element(picker));
      await tester.tap(
        find.descendant(of: picker, matching: find.text(l.formatDecimal(1))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(l.okButtonLabel));
      await tester.pumpAndSettle();
      await tap(tester, 'member-save');
      await tap(tester, 'intake-review');
      expect(find.text('Sam Applicant'), findsOneWidget);
      expect(key('member-edit-0'), findsNothing);
      expect(writes(), isEmpty);
      await tap(tester, 'intake-edit');
      await tap(tester, 'member-edit-0');
      await tester.enterText(key('member-first'), 'Robin');
      await tap(tester, 'member-save');
      await tap(tester, 'intake-review');
      expect(find.text('Robin Applicant'), findsOneWidget);
      await tap(tester, 'intake-submit');
      expect(find.text('TEST-1234'), findsOneWidget);
      final fields = Map.fromEntries((writes().single.data as FormData).fields);
      expect(fields['familyMember0firstName'], 'Robin');
      expect(fields['familyMember0gender'], 'female');
      expect(fields['familyMember0DOB'], endsWith('-01'));
      expect(fields['applying_country'], '99');
      expect(fields['answer2'], 'Visit');
      expect(fields['numFamilyMembers'], '1');
    },
  );

  for (final ar in [false, true]) {
    testWidgets(
      'family Attestation keeps each upload and link with its owner after removal (Arabic $ar)',
      (tester) async {
        await familyForm(tester, visa: false, ar: ar);
        await tap(tester, 'intake-add-member');
        expect(key('member-first'), findsNothing);
        expect(key('member-birth'), findsNothing);
        await tap(tester, 'member-relation-parents');
        await tester.enterText(key('member-link'), 'https://we.tl/remove');
        await tap(tester, 'member-save');
        await tap(tester, 'intake-add-member');
        await tap(tester, 'member-relation-spouse');
        await tap(tester, 'member-add-file');
        expect(key('member-link'), findsNothing);
        await tap(tester, 'member-save');
        await tap(tester, 'intake-add-member');
        await tap(tester, 'member-relation-child');
        await tap(tester, 'member-gender-male');
        await tester.enterText(
          key('member-link'),
          'https://we.tl.invalid/wrong',
        );
        await tap(tester, 'member-save');
        expect(key('member-save'), findsOneWidget);
        await tester.enterText(key('member-link'), 'https://we.tl/t-sample');
        await tap(tester, 'member-save');
        await tap(tester, 'member-remove-0');
        await tap(tester, 'member-confirm-remove');
        await tap(tester, 'intake-review');
        expect(find.text('https://we.tl/remove'), findsNothing);
        expect(find.text('https://we.tl/t-sample'), findsOneWidget);
        expect(writes(), isEmpty);
        await tap(tester, 'intake-submit');
        expect(find.text('TEST-1234'), findsOneWidget);
        final form = writes().single.data as FormData;
        final fields = Map.fromEntries(form.fields);
        expect(fields['app_type'], 'family');
        expect(fields['documentAttestationPackage'], 'FamilyPackage');
        expect(fields['numFamilyMembers'], '2');
        expect(fields['familyMember0relationship'], 'spouse');
        expect(fields['familyMember0gender'], '');
        expect(fields['familyMember1relationship'], 'child');
        expect(fields['familyMember1gender'], 'male');
        expect(fields['familyMember1wetransfer'], 'https://we.tl/t-sample');
        expect(
          fields.keys.where((k) => k.startsWith('familyMember2')),
          isEmpty,
        );
        expect(fields.containsKey('familyMember0firstName'), isFalse);
        expect(fields.containsKey('familyMember1DOB'), isFalse);
        expect(form.files.map((f) => f.key), ['files0', 'familyMember0files0']);
      },
    );
  }

  testWidgets(
    'switching to individual excludes all family fields and attachments',
    (tester) async {
      await familyForm(tester, visa: false);
      await tap(tester, 'intake-add-member');
      await tap(tester, 'member-relation-sibling');
      await tap(tester, 'member-add-file');
      await tap(tester, 'member-save');
      await tap(tester, 'intake-family-false');
      await tap(tester, 'intake-package');
      await tap(tester, 'intake-choice-SinglePackage');
      await tap(tester, 'intake-review');
      expect(key('member-card-0'), findsNothing);
      await tap(tester, 'intake-submit');
      final form = writes().single.data as FormData;
      final fields = Map.fromEntries(form.fields);
      expect(fields['app_type'], 'indiv');
      expect(fields.containsKey('numFamilyMembers'), isFalse);
      expect(fields.keys.where((k) => k.startsWith('familyMember')), isEmpty);
      expect(form.files.single.key, 'files0');
    },
  );

  for (final visa in [true, false]) {
    testWidgets(
      'individual application review and multipart receipt (visa $visa)',
      (tester) async {
        await open(
          tester,
          ServiceDetailRoute(
            slug: visa ? 'visa-application' : 'document-attestation',
          ),
          ar: !visa,
        );
        await tap(tester, 'service-start-application');
        await tap(tester, 'intake-review');
        expect(key('intake-submit'), findsNothing);
        await tap(tester, 'intake-nationality');
        await tap(tester, 'intake-choice-Canadian');
        await tap(tester, 'intake-residence');
        await tap(tester, 'intake-choice-Canada');
        if (visa) {
          await tap(tester, 'intake-destination');
          await tap(tester, 'intake-choice-99');
          await tester.enterText(key('intake-answer-99-2'), 'Meeting');
        } else {
          await tap(tester, 'intake-type');
          await tap(tester, 'intake-choice-Government');
          await tap(tester, 'intake-package');
          await tap(tester, 'intake-choice-SinglePackage');
          await tap(tester, 'intake-add-file');
        }
        await tap(tester, 'intake-review');
        await tap(tester, 'intake-edit');
        await tap(tester, 'intake-review');
        expect(writes(), isEmpty);
        await tap(tester, 'intake-submit');
        expect(find.text('TEST-1234'), findsOneWidget);
        final request = writes().single;
        expect(request.path, 'service-form');
        final form = request.data as FormData;
        final values = Map.fromEntries(form.fields);
        expect(values['app_type'], 'indiv');
        expect(values['service_id'], visa ? '42' : '6');
        expect(values['email'], 'test@example.invalid');
        expect(values['mobile'], '500000000');
        if (visa) {
          expect(values['DOB'], '1990-02-01');
          expect(values['answer2'], 'Meeting');
          expect(values['applying_country'], '99');
          expect(form.files, isEmpty);
        } else {
          expect(values['documentAttestationPackage'], 'SinglePackage');
          expect(form.files.single.key, 'files0');
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
