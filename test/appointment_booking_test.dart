import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/repositories/portal_access_repository_impl.dart';
import 'package:one11_group/core/domain/repositories/portal_access_repository.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/app_share_utils.dart';
import 'package:one11_group/features/account/domain/repositories/account_repository.dart';
import 'package:one11_group/features/appointments/data/models/appointment_model.dart';
import 'package:one11_group/features/appointments/data/services/appointments_clock.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment_request.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointment_booking_repository.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:one11_group/features/appointments/presentation/screens/appointment_booking_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/appointments_backend_fixture.dart';
import '../integration_test/fixtures/appointments_fixture.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

class _AppointmentShare extends AppShareUtils {
  final messages = <String>[];
  Completer<ShareResult>? pending;

  @override
  Future<ShareResult> shareText(BuildContext context, String text) async {
    messages.add(text);
    if (pending case final result?) return result.future;
    return const ShareResult('', ShareResultStatus.dismissed);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  late HomeFixtureAdapter http;
  late AppointmentsBackendFixture calendar;
  late AppointmentsFixtureClock clock;
  late String role;
  late bool linked;
  late bool hasSecond;
  late bool agentsFail;
  late bool agentsEmpty;
  late Future<ResponseBody> Function() write;
  final json = HomeFixtureAdapter.json;
  Iterable<RequestOptions> puts() =>
      http.requests.where((r) => r.method == 'PUT');
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    role = 'Client';
    linked = true;
    hasSecond = false;
    agentsFail = false;
    agentsEmpty = false;
    clock = AppointmentsFixtureClock()..date = DateTime.utc(2027, 3, 1, 4);
    calendar = AppointmentsBackendFixture();
    write = () async => json({'success': true});
    http = HomeFixtureAdapter();
    http.handler = (r) async {
      if (r.method == 'PUT') return write();
      switch (r.path) {
        case 'admin-users':
          if (agentsFail) return json({'success': false});
          return json({
            'success': true,
            'data': agentsEmpty
                ? []
                : [
                    {
                      'id': '81',
                      'name': 'Fixture Advisor',
                      'email': 'hidden@example.invalid',
                    },
                    {'id': 82, 'name': 'Agent Two', 'lastName': 'Hidden'},
                    {'id': 82, 'name': 'Repeated'},
                    {'id': 0, 'name': 'Missing ID'},
                    {'id': 83, 'name': '  '},
                  ],
          });
        case 'appointment-form':
          return json({
            'services': [
              {'id': 8, 'name': 'Immigration', 'slug': 'immigration'},
            ],
            'countryCodes': [
              {'alpha2Code': 'AE', 'name': 'UAE', 'callingCodes': '971'},
            ],
          });
        case 'service-form/upload-limits':
          return json({'max_upload_size_bytes': 10485760});
        case 'profile':
          return json({
            'data': {
              'id': 101,
              'name': 'Client',
              'email': 'test@example.org',
              'roles': [
                {'name': role},
              ],
            },
          });
        case 'applications':
          return json({
            'data': [
              {
                'id': 101,
                'applicationUsers': [
                  if (hasSecond)
                    {
                      'user_id': 101,
                      'application': {
                        'id': 32,
                        'app_main_id': 10002,
                        'created_at': '2027-01-04T08:00:00Z',
                        'service': {'en_name': 'Another application'},
                      },
                    },
                  if (linked)
                    {
                      'user_id': 101,
                      'application': {
                        'id': 31,
                        'app_main_id': 10001,
                        'created_at': '2027-01-04T08:00:00Z',
                        'service': {
                          'en_name': 'Test visa',
                          'ar_name': 'تأشيرة اختبار',
                        },
                      },
                    },
                ],
              },
            ],
          });
        default:
          return calendar.respond(r);
      }
    };
  });
  tearDown(resetInjection);
  Future<void> install() async {
    getIt<Dio>().httpClientAdapter = http;
    await getIt.unregister<AppointmentsClock>();
    getIt.registerSingleton<AppointmentsClock>(clock);
    await getIt<AuthBloc>().signIn(
      const SessionTokens(accessToken: 'fixture-only'),
    );
  }

  AppointmentRequest slot({
    int? id = 31,
    int day = 2,
    int hour = 11,
    int minute = 0,
    MeetingType type = MeetingType.virtual,
    String location = '',
    Appointment? original,
    AppointmentAgent? agent,
  }) => AppointmentRequest(
    agent: agent,
    applicationId: id,
    day: DateTime.utc(2027, 3, day),
    hour: hour,
    minute: minute,
    type: type,
    location: location,
    original: original,
  );

  Map appointmentRow() =>
      ((calendar.details as Map)['appointments'] as List).single as Map;

  void setAgent(int id) {
    appointmentRow()['company_user'] = {
      'id': id,
      'name': 'Fixture Advisor',
      'email': 'private@example.invalid',
    };
  }

  group('Appointment requests', () {
    late AppointmentBookingRepository repo;
    setUp(() async {
      await configureInjection('dev');
      await install();
      repo = getIt<AppointmentBookingRepository>();
    });
    Future<Appointment> detail() async {
      final source = getIt<AppointmentsRepository>();
      final event = (await source.getList())
          .getOrElse(() => fail('calendar'))
          .single;
      return (await source.getDetails(event)).getOrElse(() => fail('detail'));
    }

    test('profile prefill never crosses sign-in sessions', () async {
      final profiles = http.requests.where((r) => r.path == 'profile');
      expect((await repo.formProfile()).isRight(), isTrue);
      expect((await repo.formProfile()).isRight(), isTrue);
      expect(profiles.length, 1);
      await getIt<AuthBloc>().signOut();
      await getIt<AuthBloc>().signIn(
        const SessionTokens(accessToken: 'other-fixture'),
      );
      expect((await repo.formProfile()).isLeft(), isTrue);
      final next = getIt<AppointmentBookingRepository>();
      expect((await next.formProfile()).isRight(), isTrue);
      expect(profiles.length, 2);
    });

    test('prefilled client role cannot authorize a write', () async {
      expect((await repo.formProfile()).isRight(), isTrue);
      role = 'Owner';
      expect((await repo.submit(slot(id: null))).isLeft(), isTrue);
      expect(puts(), isEmpty);
    });

    test(
      'new request sends one authenticated PUT with the numeric application ID',
      () async {
        final pending = Completer<ResponseBody>();
        write = () => pending.future;
        final first = repo.submit(slot(minute: 5));
        expect((await repo.submit(slot())).isLeft(), isTrue);
        pending.complete(json({'success': true}));
        expect(
          (await first).toOption().toNullable(),
          AppointmentRequestResult.submitted,
        );
        expect((await repo.submit(slot())).isLeft(), isTrue);
        expect(puts().single.path, 'appointments/0');
        expect(puts().single.headers['Authorization'], 'Bearer fixture-only');
        expect(puts().single.data, {
          'application_id': 31,
          'date': '2027-03-02',
          'time': '11:05',
          'type': 'Virtual',
        });
      },
    );

    test(
      'rejects invalid UAE times, weekends, blank locations and wrong ownership',
      () async {
        for (final item in [
          slot(day: 1, hour: 8),
          slot(hour: 8, minute: 59),
          slot(hour: 18, minute: 1),
          slot(day: 6),
          slot(day: 7),
          slot(type: MeetingType.physical, location: '  '),
        ]) {
          expect((await repo.submit(item)).isLeft(), isTrue);
        }
        expect(http.requests, isEmpty);
        expect(slot(hour: 9).validAt(clock.now()), isTrue);
        expect(slot(hour: 18).validAt(clock.now()), isTrue);
        expect(
          slot(day: 1, hour: 9).validAt(DateTime.utc(2027, 3, 1, 5)),
          isFalse,
        );
        expect((await repo.submit(slot(id: 10001))).isLeft(), isTrue);
        role = 'Admin';
        expect((await repo.submit(slot())).isLeft(), isTrue);
        role = 'Client';
        linked = false;
        expect((await repo.submit(slot())).isLeft(), isTrue);
        expect(puts(), isEmpty);
      },
    );

    test(
      'reschedule rechecks the event and sends the appointment ID without reassignment',
      () async {
        setAgent(81);
        final existing = await detail();
        expect(
          (await repo.submit(
            slot(original: existing, day: 1, hour: 10),
          )).isLeft(),
          isTrue,
        );
        final result = await repo.submit(
          slot(
            original: existing,
            type: MeetingType.physical,
            location: '  Office A  ',
          ),
        );
        expect(
          result.toOption().toNullable(),
          AppointmentRequestResult.submitted,
        );
        expect(
          http.requests.where((r) => r.path == 'appointment-details'),
          hasLength(2),
        );
        expect(puts().single.path, 'appointments/21');
        expect(puts().single.data, {
          'date': '2027-03-02',
          'time': '11:00',
          'type': 'Physical',
          'location': 'Office A',
        });
      },
    );

    test(
      'requests require agents from the current form and unchanged assignment',
      () async {
        const agent = (id: 81, name: 'Fixture Advisor');
        expect((await repo.submit(slot(agent: agent))).isLeft(), isTrue);
        await repo.options();
        final agents = (await repo.agents()).getOrElse(() => fail('agents'));
        expect(agents, [agent, (id: 82, name: 'Agent Two')]);
        expect(
          (await repo.submit(slot(agent: (id: 10, name: 'Other')))).isLeft(),
          isTrue,
        );
        setAgent(81);
        final current = await detail();
        expect(current.advisorId, 81);
        setAgent(82);
        expect(
          (await repo.submit(slot(original: current, agent: agent))).isLeft(),
          isTrue,
        );
        expect(puts(), isEmpty);
      },
    );

    test(
      'one chosen agent sends a single ID for a linked appointment',
      () async {
        await repo.options();
        final agents = (await repo.agents()).getOrElse(() => fail('agents'));
        final request = slot(agent: agents.last);
        expect(
          (await repo.submit(request)).toOption().toNullable(),
          AppointmentRequestResult.submitted,
        );
        expect((await repo.submit(request)).isLeft(), isTrue);
        expect(puts().single.data['application_id'], 31);
        expect(puts().single.data['admin_id'], [82]);
      },
    );

    test(
      'standalone requests require client access and a current session',
      () async {
        role = 'Owner';
        expect((await repo.submit(slot(id: null))).isLeft(), isTrue);
        role = 'Client';
        await getIt<AuthBloc>().signOut();
        expect((await repo.agents()).isLeft(), isTrue);
        expect((await repo.submit(slot(id: null))).isLeft(), isTrue);
        expect(puts(), isEmpty);
      },
    );

    test('conflicting staff IDs cannot be offered as an agent', () async {
      setAgent(81);
      appointmentRow()['company_id'] = '83';
      final current = await detail();
      expect(current.canRequestSameAgent, isFalse);
      expect(current.advisor, isEmpty);
    });

    test(
      'missing appointment, changed detail and changed session never write',
      () async {
        final existing = await detail();
        calendar.details = {...AppointmentsBackendFixture.detail(), 'id': 32};
        expect((await repo.submit(slot(original: existing))).isLeft(), isTrue);
        calendar.events.clear();
        expect((await repo.submit(slot(original: existing))).isLeft(), isTrue);
        await getIt<AuthBloc>().signOut();
        expect((await repo.options()).isLeft(), isTrue);
        expect((await repo.submit(slot())).isLeft(), isTrue);
        expect(puts(), isEmpty);
      },
    );

    test('the session cannot switch during application verification', () async {
      final check = Completer<void>();
      final resume = Completer<void>();
      final handle = http.handler!;
      http.handler = (r) async {
        if (r.path == 'applications') {
          check.complete();
          await resume.future;
        }
        return handle(r);
      };
      final result = repo.submit(slot());
      await check.future;
      await getIt<AuthBloc>().signOut();
      resume.complete();
      expect((await result).isLeft(), isTrue);
      expect(puts(), isEmpty);
    });

    test(
      'HTTP 200 false and 422 reject, malformed success blocks a repeat',
      () async {
        write = () async => json({'success': false});
        expect(
          (await repo.submit(slot())).toOption().toNullable(),
          AppointmentRequestResult.rejected,
        );
        write = () async => json({}, status: 422);
        expect(
          (await repo.submit(slot())).toOption().toNullable(),
          AppointmentRequestResult.rejected,
        );
        write = () async => json({'success': 'true'});
        expect(
          (await repo.submit(slot())).toOption().toNullable(),
          AppointmentRequestResult.uncertain,
        );
        expect((await repo.submit(slot())).isLeft(), isTrue);
        expect(puts(), hasLength(3));
      },
    );
  });

  Finder key(String k) => find.byKey(ValueKey(k));
  Future<void> tap(WidgetTester tester, Finder target) async {
    await Scrollable.ensureVisible(tester.element(target), alignment: .45);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    bool arabic = false,
    bool realGuard = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = arabic
        ? const Size(320, 568)
        : const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAuthApp(
      tester,
      route: HomeRoute(children: [AppointmentsRoute()]),
      catalogueFixtures: false,
      afterInjection: () async {
        await install();
        if (realGuard) {
          await getIt.unregister<PortalAccessRepository>();
          getIt.registerSingleton<PortalAccessRepository>(
            PortalAccessRepositoryImpl(
              getIt<AuthBloc>(),
              getIt<AccountRepository>(),
            ),
          );
        }
      },
      language: arabic ? LanguageEnum.arabic : LanguageEnum.english,
    );
  }

  Future<void> chooseTime(WidgetTester tester) async {
    await tap(tester, key('booking-time'));
    final l = MaterialLocalizations.of(
      tester.element(find.byType(TimePickerDialog)),
    );
    await tap(tester, find.text(l.okButtonLabel));
  }

  for (final arabic in [false, true]) {
    testWidgets('shares only the localized summary, Arabic=$arabic', (
      tester,
    ) async {
      appointmentRow()['type'] = 'Phone';
      appointmentRow()['link'] = 'https://example.invalid/secret';
      await open(tester, arabic: arabic);
      final share = _AppointmentShare();
      await getIt.unregister<AppShareUtils>();
      getIt.registerSingleton<AppShareUtils>(share);
      await tap(tester, key('appointment-item-21'));
      expect(find.text(arabic ? 'اللقاء مع' : 'Meeting with'), findsOneWidget);
      expect(find.text('Fixture Advisor'), findsOneWidget);
      await tap(tester, key('appointment-share'));
      final message = share.messages.single;
      expect(key('appointment-share-whatsapp'), findsNothing);
      expect(key('appointment-reschedule'), findsNothing);
      final title = arabic ? 'خدمة تجريبية' : 'Sample Service';
      expect(message, startsWith('111 Group · $title\n\n'));
      expect(message, contains('Fixture Advisor'));
      expect(
        message,
        contains(arabic ? 'الوقت (الإمارات)' : 'Time (UAE): 10:00 AM'),
      );
      expect(
        message,
        contains(arabic ? 'نوع الموعد' : 'Meeting type: Phone call'),
      );
      expect(message, contains(arabic ? 'الحالة' : 'Status: Confirmed'));
      for (final private in ['10001', 'example.invalid', 'secret']) {
        expect(message, isNot(contains(private)));
      }
      expect(puts(), isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('only one share sheet opens and cancellation allows retry', (
    tester,
  ) async {
    await open(tester);
    final share = _AppointmentShare()..pending = Completer<ShareResult>();
    await getIt.unregister<AppShareUtils>();
    getIt.registerSingleton<AppShareUtils>(share);
    await tap(tester, key('appointment-item-21'));
    await tap(tester, key('appointment-share'));
    await tap(tester, key('appointment-share'));
    expect(share.messages, hasLength(1));
    share.pending!.complete(const ShareResult('', ShareResultStatus.dismissed));
    share.pending = null;
    await tester.pumpAndSettle();
    await tap(tester, key('appointment-share'));
    expect(share.messages, hasLength(2));
    expect(puts(), isEmpty);
  });

  // The rescheduling form is still supported internally. Exercise it in
  // isolation now that appointment details only expose sharing.
  Future<void> openRescheduleForm(WidgetTester tester) async {
    final context = tester.element(key('appointment-item-21'));
    final event = AppointmentModel.calendar(calendar.events).single;
    final original = AppointmentModel.details(calendar.details, event)!;
    unawaited(
      AppointmentBookingScreen.open(
        context,
        selected: event.displayStart,
        original: original,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('UAE noon is 12 PM in the form and review and 12:00 in the API', (
    tester,
  ) async {
    clock.date = DateTime.utc(2027, 3, 1, 7, 30);
    await open(tester);
    await tap(tester, key('appointments-book'));
    await tap(tester, key('schedule-time'));
    final picker = tester.widget<TimePickerDialog>(
      find.byType(TimePickerDialog),
    );
    expect(picker.initialTime, const TimeOfDay(hour: 12, minute: 0));
    await tap(tester, find.text('OK'));
    expect(find.text('12:00 PM'), findsOneWidget);
    await tap(tester, key('schedule-send'));
    expect(find.text('12:00 PM'), findsOneWidget);
    await tap(tester, key('booking-send'));
    expect(puts().single.data['time'], '12:00');
    expect(find.text('12:00 PM'), findsOneWidget);
    expect(find.text('Any available agent'), findsOneWidget);
    expect(find.text('Back to appointments'), findsOneWidget);
    expect(find.text('Reference #'), findsNothing);
    expect(find.textContaining('registered email'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(key('appointments-book'), findsOneWidget);
    expect(key('schedule-send'), findsNothing);
    expect(puts(), hasLength(1));
  });

  testWidgets(
    'direct booking reuses calendar profile and selects one agent in a dialog',
    (tester) async {
      linked = false;
      await open(tester, realGuard: true);
      final profiles = http.requests.where((r) => r.path == 'profile');
      final before = profiles.length;
      expect(before, greaterThan(0));
      await tap(tester, key('appointments-book'));
      expect(profiles.length, before);
      expect(
        http.requests.where(
          (r) =>
              r.path == 'appointment-form' ||
              r.path == 'service-form/upload-limits',
        ),
        isEmpty,
      );
      expect(key('schedule-agent'), findsOneWidget);
      expect(find.textContaining('test@example.org'), findsOneWidget);
      expect(http.requests.where((r) => r.path == 'admin-users'), isEmpty);
      for (final id in ['first', 'last', 'email', 'agent']) {
        expect(key('schedule-$id'), findsOneWidget);
      }
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(Dialog), findsNothing);
      expect(
        tester.getTopLeft(key('schedule-agent')).dy,
        greaterThan(tester.getTopLeft(key('schedule-email')).dy),
      );
      await tap(tester, key('schedule-time'));
      final l = MaterialLocalizations.of(
        tester.element(find.byType(TimePickerDialog)),
      );
      await tap(tester, find.text(l.okButtonLabel));
      await tap(tester, key('schedule-agent'));
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(Checkbox), findsNothing);
      expect(profiles.length, before);
      expect(find.textContaining('hidden@example.invalid'), findsNothing);
      expect(find.text('Repeated'), findsNothing);
      await tap(tester, key('booking-agent-82'));
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('Agent Two'), findsOneWidget);
      await tap(tester, key('schedule-send'));
      expect(find.text('Agent Two'), findsOneWidget);
      await tap(tester, key('booking-edit'));
      await tap(tester, key('schedule-agent'));
      await tap(tester, key('booking-agents-close'));
      expect(find.text('Agent Two'), findsOneWidget);
      await tap(tester, key('schedule-agent'));
      await tap(tester, key('booking-agent-81'));
      expect(find.text('Agent Two'), findsNothing);
      expect(find.text('Fixture Advisor'), findsOneWidget);
      await tap(tester, key('schedule-send'));
      expect(puts(), isEmpty);
      write = () async {
        calendar.directRows.add(
          AppointmentsBackendFixture.direct()
            ..['date'] = '2027-03-01'
            ..['time'] = '10:00'
            ..['company_user'] = {'id': 81, 'name': 'Fixture Advisor'},
        );
        return json({'success': true});
      };
      await tap(tester, key('booking-send'));
      expect(puts().single.path, 'appointments/0');
      expect(puts().single.data, {
        'date': '2027-03-01',
        'time': '10:00',
        'type': 'Virtual',
        'admin_id': [81],
      });
      expect(http.requests.where((r) => r.path == 'applications'), isEmpty);
      final users = http.requests.where((r) => r.path == 'admin-users').single;
      expect(users.headers['Authorization'], 'Bearer fixture-only');
      expect(key('booking-form'), findsNothing);
      expect(
        find.text('Your appointment request has been submitted!'),
        findsOneWidget,
      );
      expect(find.text('Fixture Advisor'), findsOneWidget);
      expect(find.text('Video call'), findsOneWidget);
      expect(find.textContaining('test@example.org'), findsNothing);
      await tap(tester, find.text('Done'));
      expect(key('appointments-book'), findsOneWidget);
      final row = key('appointment-item-62');
      final summary = find.descendant(
        of: row,
        matching: find.textContaining(
          'Video call · Pending · Fixture Advisor',
          findRichText: true,
        ),
      );
      expect(summary, findsOneWidget);
      await tap(tester, key('appointments-list-tab'));
      expect(summary, findsOneWidget);
      await tap(tester, row);
      expect(find.text('Pending'), findsOneWidget);
      expect(
        http.requests.where((r) => r.path == 'appointment-details'),
        isEmpty,
      );
      expect(puts(), hasLength(1));
    },
  );

  testWidgets(
    'compact Arabic confirmation shows the requested location and closes once',
    (tester) async {
      await open(tester, arabic: true);
      await tap(tester, key('appointments-book'));
      await tap(tester, key('schedule-physical'));
      await tester.enterText(key('schedule-location'), 'مكتب دبي');
      await tap(tester, key('schedule-time'));
      final local = MaterialLocalizations.of(
        tester.element(find.byType(TimePickerDialog)),
      );
      await tap(tester, find.text(local.okButtonLabel));
      await tap(tester, key('schedule-send'));
      await tap(tester, key('booking-send'));
      expect(find.text('تم إرسال طلب الموعد!'), findsOneWidget);
      expect(find.text('مكتب دبي'), findsOneWidget);
      expect(find.text('أي موظف متاح'), findsOneWidget);
      expect(find.text('العودة إلى المواعيد'), findsOneWidget);
      await tap(tester, find.byTooltip(local.backButtonTooltip));
      expect(key('appointments-book'), findsOneWidget);
      expect(puts(), hasLength(1));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('service and appointment drafts stay separate when switching', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, key('appointments-book'));
    await tap(tester, key('schedule-agent'));
    await tap(tester, key('booking-agent-81'));
    await tap(tester, key('schedule-service'));
    await tap(tester, find.text('Immigration'));
    expect(key('schedule-agent'), findsNothing);
    expect(key('schedule-document'), findsOneWidget);
    await tester.enterText(key('schedule-first'), 'Service applicant');
    await tap(tester, key('schedule-service'));
    await tap(tester, key('schedule-only'));
    expect(key('schedule-document'), findsNothing);
    expect(find.text('Service applicant'), findsNothing);
    expect(find.text('Fixture Advisor'), findsOneWidget);
    expect(puts(), isEmpty);
  });

  testWidgets('agent selector handles failure, empty list, retry and logout', (
    tester,
  ) async {
    agentsFail = true;
    await open(tester);
    await tap(tester, key('appointments-book'));
    expect(key('schedule-agent'), findsOneWidget);
    await tap(tester, key('schedule-agent'));
    expect(find.text('Couldn’t load agents.'), findsOneWidget);
    agentsFail = false;
    agentsEmpty = true;
    await tap(tester, key('booking-agents-retry'));
    expect(find.text('No agents are listed right now.'), findsOneWidget);
    agentsEmpty = false;
    await tap(tester, key('booking-agents-retry'));
    expect(find.text('Agent Two'), findsOneWidget);
    await getIt<AuthBloc>().signOut();
    await tester.pumpAndSettle();
    expect(find.text('Agent Two'), findsNothing);
    expect(key('booking-form'), findsNothing);
    expect(puts(), isEmpty);
  });

  testWidgets('Arabic rescheduling can select and clear a single agent', (
    tester,
  ) async {
    setAgent(81);
    await open(tester, arabic: true);
    await openRescheduleForm(tester);
    expect(find.text('أي موظف متاح'), findsOneWidget);
    await tap(tester, key('schedule-agent'));
    await tap(tester, key('booking-agent-81'));
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Fixture Advisor'), findsOneWidget);
    await tap(tester, key('schedule-agent'));
    await tap(tester, key('booking-agent-any'));
    expect(find.text('أي موظف متاح'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(puts(), isEmpty);
  });

  testWidgets('unlinked appointment has a fallback and no rescheduling', (
    tester,
  ) async {
    calendar.events = [AppointmentsBackendFixture.event(main: null)];
    await open(tester);
    await tap(tester, key('appointment-item-21'));
    expect(find.text('Agent not specified'), findsOneWidget);
    expect(key('appointment-share'), findsOneWidget);
    expect(key('appointment-reschedule'), findsNothing);
    expect(
      http.requests.where((r) => r.path == 'appointment-details'),
      isEmpty,
    );
  });

  testWidgets('reschedule can request the current agent after review', (
    tester,
  ) async {
    appointmentRow()['company_id'] = '81';
    await open(tester);
    await openRescheduleForm(tester);
    await tap(tester, key('schedule-agent'));
    await tap(tester, key('booking-agent-81'));
    await tap(tester, key('booking-date'));
    final picker = find.byType(DatePickerDialog);
    final l = MaterialLocalizations.of(tester.element(picker));
    await tap(
      tester,
      find.descendant(of: picker, matching: find.text(l.formatDecimal(2))),
    );
    await tap(tester, find.text(l.okButtonLabel));
    await chooseTime(tester);
    await tap(tester, key('booking-review'));
    expect(find.text('Fixture Advisor'), findsOneWidget);
    expect(puts(), isEmpty);
    await tap(tester, key('booking-send'));
    expect(puts().single.data['admin_id'], [81]);
  });

  testWidgets('book, review, edit, submit then refresh calendar', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, key('appointments-book'));
    await tap(tester, key('schedule-service'));
    await tap(tester, key('schedule-existing'));
    expect(find.textContaining('Test visa'), findsOneWidget);
    await tap(tester, key('booking-physical'));
    await chooseTime(tester);
    await tap(tester, key('booking-review'));
    expect(find.text('Enter the meeting location.'), findsOneWidget);
    await tester.enterText(key('booking-location'), 'Test Office');
    await tap(tester, key('booking-review'));
    await tap(tester, key('booking-edit'));
    await tap(tester, key('booking-phone'));
    await tap(tester, key('booking-review'));
    expect(puts(), isEmpty);
    await tap(tester, key('booking-send'));
    expect(puts().single.data, {
      'application_id': 31,
      'type': 'Phone',
      'date': '2027-03-01',
      'time': '10:00',
    });
    expect(key('booking-form'), findsNothing);
    expect(find.text('Phone call'), findsOneWidget);
    expect(find.text('Test Office'), findsNothing);
    expect(key('booking-send'), findsNothing);
    await tap(tester, key('schedule-view'));
    expect(http.requests.where((r) => r.path == 'calendar'), hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Arabic request keeps the original appointment and handles errors',
    (tester) async {
      await open(tester, arabic: true);
      await openRescheduleForm(tester);
      expect(key('schedule-agent'), findsOneWidget);
      expect(find.textContaining('يبقى موعدك الأصلي'), findsOneWidget);
      await tap(tester, key('booking-date'));
      final picker = find.byType(DatePickerDialog);
      final l = MaterialLocalizations.of(tester.element(picker));
      await tap(
        tester,
        find.descendant(of: picker, matching: find.text(l.formatDecimal(2))),
      );
      await tap(tester, find.text(l.okButtonLabel));
      await chooseTime(tester);
      await tap(tester, key('booking-review'));
      expect(puts(), isEmpty);
      write = () async => json({'success': false});
      await tap(tester, key('booking-send'));
      expect(puts().single.path, 'appointments/21');
      expect(find.textContaining('لم يُقبل طلبك'), findsOneWidget);
      expect(key('booking-form'), findsOneWidget);
      await getIt<AuthBloc>().signOut();
      await tester.pumpAndSettle();
      expect(key('booking-form'), findsNothing);
      expect(find.textContaining('تأشيرة اختبار'), findsNothing);
    },
  );

  testWidgets('existing-application option requires a linked application', (
    tester,
  ) async {
    linked = false;
    await open(tester);
    await tap(tester, key('appointments-book'));
    await tap(tester, key('schedule-service'));
    await tap(tester, key('schedule-existing'));
    expect(
      find.textContaining('You need a linked application'),
      findsOneWidget,
    );
    expect(key('booking-form'), findsNothing);
    expect(puts(), isEmpty);
  });

  testWidgets(
    'explicit selection and missing acknowledgement return to calendar without retry',
    (tester) async {
      hasSecond = true;
      write = () async => json({}, status: 503);
      await open(tester);
      await tap(tester, key('appointments-book'));
      await tap(tester, key('schedule-service'));
      await tap(tester, key('schedule-existing'));
      await tap(tester, key('booking-application-32'));
      await chooseTime(tester);
      await tap(tester, key('booking-review'));
      await tap(tester, key('booking-send'));
      expect(find.textContaining('Check the calendar'), findsOneWidget);
      await tap(tester, find.text('Back to appointments'));
      expect(puts().single.data['application_id'], 32);
      expect(http.requests.where((r) => r.path == 'calendar'), hasLength(2));
    },
  );

  testWidgets(
    'booking from List selects the requested day and reloads both views',
    (tester) async {
      await open(tester);
      await tap(tester, key('appointments-list-tab'));
      await tap(tester, key('appointments-book'));
      await tap(tester, key('schedule-service'));
      await tap(tester, key('schedule-existing'));
      await chooseTime(tester);
      await tap(tester, key('booking-date'));
      final picker = find.byType(DatePickerDialog);
      final l = MaterialLocalizations.of(tester.element(picker));
      await tap(
        tester,
        find.descendant(of: picker, matching: find.text(l.formatDecimal(2))),
      );
      await tap(tester, find.text(l.okButtonLabel));
      await tap(tester, key('booking-review'));
      write = () async {
        calendar.events.add(
          AppointmentsBackendFixture.event(
            id: 22,
            start: '2027-03-02 10:00:00',
          ),
        );
        return json({'success': true});
      };
      await tap(tester, key('booking-send'));
      expect(puts().single.path, 'appointments/0');
      await tap(tester, key('schedule-view'));
      expect(key('appointment-item-21'), findsOneWidget);
      expect(key('appointment-item-22'), findsOneWidget);
      await tap(tester, key('appointments-calendar-tab'));
      expect(key('appointment-item-22'), findsOneWidget);
      expect(key('appointment-item-21'), findsNothing);
    },
  );
}
