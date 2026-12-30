import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/appointments/data/services/appointments_clock.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment_request.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointment_booking_repository.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/appointments_backend_fixture.dart';
import '../integration_test/fixtures/appointments_fixture.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  late HomeFixtureAdapter http;
  late AppointmentsBackendFixture calendar;
  late AppointmentsFixtureClock clock;
  late String role;
  late bool linked;
  late bool hasSecond;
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
    clock = AppointmentsFixtureClock()..date = DateTime.utc(2027, 3, 1, 4);
    calendar = AppointmentsBackendFixture();
    write = () async => json({'success': true});
    http = HomeFixtureAdapter();
    http.handler = (r) async {
      if (r.method == 'PUT') return write();
      switch (r.path) {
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
    int id = 31,
    int day = 2,
    int hour = 11,
    int minute = 0,
    MeetingType type = MeetingType.virtual,
    String location = '',
    Appointment? original,
  }) => AppointmentRequest(
    applicationId: id,
    day: DateTime.utc(2027, 3, day),
    hour: hour,
    minute: minute,
    type: type,
    location: location,
    original: original,
  );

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

  Future<void> open(WidgetTester tester, {bool arabic = false}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = arabic
        ? const Size(320, 568)
        : const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpAuthApp(
      tester,
      route: const HomeRoute(children: [AppointmentsRoute()]),
      catalogueFixtures: false,
      afterInjection: install,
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
    expect(http.requests.where((r) => r.path == 'calendar'), hasLength(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Arabic request keeps the original appointment and handles errors',
    (tester) async {
      await open(tester, arabic: true);
      await tap(tester, key('appointment-item-21'));
      await tap(tester, key('appointment-reschedule'));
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
    'rescheduling from List selects the requested day and reloads both views',
    (tester) async {
      await open(tester);
      await tap(tester, key('appointments-list-tab'));
      await tap(tester, key('appointment-item-21'));
      await tap(tester, key('appointment-reschedule'));
      await chooseTime(tester);
      await tap(tester, key('booking-review'));
      expect(
        find.textContaining('different from the original'),
        findsOneWidget,
      );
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
      expect(puts().single.path, 'appointments/21');
      expect(key('appointment-item-21'), findsOneWidget);
      expect(key('appointment-item-22'), findsOneWidget);
      await tap(tester, key('appointments-calendar-tab'));
      expect(key('appointment-item-22'), findsOneWidget);
      expect(key('appointment-item-21'), findsNothing);
    },
  );
}
