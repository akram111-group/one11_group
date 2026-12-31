import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/account/domain/entities/account_overview.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:one11_group/features/appointments/presentation/blocs/appointments/appointments_bloc.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/appointments_backend_fixture.dart';
import '../integration_test/fixtures/content_backend_fixture.dart';
import '../integration_test/fixtures/home_reference_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late HomeReferenceFixture fixture;
  late AppointmentsBackendFixture api;
  late AppointmentsRepository repo;
  late List<RequestOptions> requests;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    await configureInjection('dev');
    fixture = await HomeReferenceFixture.install();
    api = AppointmentsBackendFixture();
    await api.install(fixture);
    requests = fixture.content.requests;
    repo = getIt<AppointmentsRepository>();
  });
  tearDown(() async {
    fixture.close();
    await resetInjection();
  });
  Future<Appointment> first() async => (await repo.getList())
      .getOrElse(() => throw StateError('Calendar failed'))
      .first;

  test(
    'one authenticated GET per feed serves concurrent views and UAE dates across UTC midnight',
    () async {
      api.events.add(
        AppointmentsBackendFixture.event(id: 22, start: '2027-03-02 00:05:00'),
      );
      final month = repo.getMonth(DateTime.utc(2027, 3));
      final day = repo.getDay(DateTime.utc(2027, 3, 2));
      final list = repo.getList();
      expect((await month).toOption().toNullable()!.days, {1, 2});
      final second = (await day).toOption().toNullable()!.single;
      expect(second.startsAtUtc, DateTime.utc(2027, 3, 1, 20, 5));
      expect(second.displayStart.day, 2);
      expect((await list).toOption().toNullable(), hasLength(2));
      expect(
        requests.map((r) => r.path),
        unorderedEquals(['calendar', 'all-applications-appointment']),
      );
      for (final request in requests) {
        expect(request.method, 'GET');
        expect(request.queryParameters, isEmpty);
        expect(request.headers['Authorization'], startsWith('Bearer '));
        expect(request.headers['Accept'], 'application/json');
      }
    },
  );

  test(
    'direct request is visible once on its UAE day, list and details without a second lookup',
    () async {
      api.directRows = [
        AppointmentsBackendFixture.direct(),
        AppointmentsBackendFixture.direct()..['id'] = '62',
        AppointmentsBackendFixture.direct(id: 21),
        AppointmentsBackendFixture.direct(id: 63)..['application_id'] = 31,
      ];
      final day = DateTime.utc(2027, 3, 2);
      final month = (await repo.getMonth(day)).toOption().toNullable()!;
      expect(month.days, {1, 2});
      expect(month.partial, isFalse);
      final list = (await repo.getList()).toOption().toNullable()!;
      expect(list.map((item) => item.id), ['21', '62']);
      expect(list.first.mainId, '10001');
      final event = (await repo.getDay(day)).toOption().toNullable()!.single;
      expect(event.startsAtUtc, DateTime.utc(2027, 3, 2, 11, 25));
      expect(event.status, 'pending');
      expect(event.format, AppointmentFormat.videoCall);
      expect(
        (await repo.getDetails(event)).toOption().toNullable(),
        same(event),
      );
      expect(requests, hasLength(2));
      api.directRows.first['status'] = 'approved';
      api.directRows = [api.directRows.first];
      expect(
        (await repo.getList(
          refresh: true,
        )).toOption().toNullable()!.last.status,
        'approved',
      );
    },
  );

  test('staff never request the client payload', () async {
    fixture.session.account.overview = const AccountOverview(
      name: 'Staff',
      email: '',
      userId: 101,
      roles: {'Manager'},
    );
    expect((await first()).id, '21');
    expect(requests.single.path, 'calendar');
  });

  test(
    'unexpected client, foreign and malformed records never leak into either view',
    () async {
      final day = DateTime.utc(2027, 3, 2);
      api.clientId = 102;
      api.directRows = [AppointmentsBackendFixture.direct()];
      expect((await first()).id, '21');
      expect((await repo.getDay(day)).toOption().toNullable(), isEmpty);
      api.clientId = 101;
      api.directRows.addAll([
        AppointmentsBackendFixture.direct(id: 71)..['user_id'] = 102,
        AppointmentsBackendFixture.direct(id: 72)..['date'] = '2027-02-30',
      ]);
      final month = (await repo.getMonth(
        day,
        refresh: true,
      )).toOption().toNullable()!;
      expect(month.partial, isTrue);
      expect(
        (await repo.getList()).toOption().toNullable()!.map(
          (event) => event.id,
        ),
        ['21', '62'],
      );
    },
  );

  test(
    'direct feed failures keep calendar records and recover on refresh',
    () async {
      final day = DateTime.utc(2027, 3, 2);
      api.directStatus = 503;
      expect(
        (await repo.getMonth(day)).toOption().toNullable()!.partial,
        isTrue,
      );
      expect((await first()).id, '21');
      api.directStatus = 200;
      api.directRows = [AppointmentsBackendFixture.direct()];
      expect(
        (await repo.getMonth(
          day,
          refresh: true,
        )).toOption().toNullable()!.partial,
        isFalse,
      );
      expect((await repo.getDay(day)).toOption().toNullable()!.single.id, '62');
      api.directStatus = 403;
      expect((await repo.getList(refresh: true)).isLeft(), isTrue);
    },
  );

  for (final sub in [false, true]) {
    test(
      'detail uses only the selected ${sub ? "sub" : "main"} application identifier',
      () async {
        if (sub) {
          api.events = [AppointmentsBackendFixture.event(sub: 204)];
          api.details = AppointmentsBackendFixture.detail(sub: 204);
        }
        final event = await first();
        final detail = (await repo.getDetails(event)).toOption().toNullable()!;
        expect(requests.last.path, 'appointment-details');
        expect(requests.last.method, 'GET');
        expect(requests.last.queryParameters, {
          'appointmentId': 21,
          if (sub) 'appSubId': '204' else 'appMainId': '10001',
        });
        expect(requests.last.headers['Authorization'], startsWith('Bearer '));
        expect(detail.advisor, 'Fixture Advisor');
        expect(detail.status, 'confirmed');
        expect(detail.label(true), 'خدمة تجريبية');
        expect(detail.format, isNull);
      },
    );
  }

  for (final sub in [null, 'CASE-0042-01']) {
    test(
      'calendar and details keep the full reference with sub=$sub',
      () async {
        api.events = [
          AppointmentsBackendFixture.event(start: '2027-03-01 10:00')
            ..['appMainId'] = 'CASE-0042'
            ..['appSubId'] = sub,
        ];
        api.details = AppointmentsBackendFixture.detail()
          ..['app_main_id'] = 'CASE-0042'
          ..['app_sub_id'] = sub;
        final event = await first();
        expect(event.mainId, 'CASE-0042');
        expect(event.subId, sub);
        final detail = (await repo.getDetails(event)).toOption().toNullable()!;
        expect(detail.applicationId, 31);
        expect(requests.last.queryParameters, {
          'appointmentId': 21,
          if (sub == null) 'appMainId': 'CASE-0042' else 'appSubId': sub,
        });
        api.details = AppointmentsBackendFixture.detail()
          ..['app_main_id'] = 'OTHER-0042'
          ..['app_sub_id'] = sub;
        expect((await repo.getDetails(event)).isLeft(), isTrue);
      },
    );
  }

  test(
    'unlinked appointments use the summary and outside IDs never make a detail request',
    () async {
      api.events = [
        AppointmentsBackendFixture.event(main: null)..['service'] = null,
      ];
      final original = await first();
      expect((await repo.getDetails(original)).isRight(), isTrue);
      final other = Appointment(
        id: '42',
        mainId: '7',
        title: '',
        arabicTitle: '',
        startsAtUtc: DateTime.utc(2027),
        utcOffsetMinutes: 240,
      );
      expect((await repo.getDetails(other)).isLeft(), isTrue);
      expect(requests, hasLength(2));
    },
  );

  test(
    'missing, mismatched or unrelated detail records cannot appear in the sheet',
    () async {
      final original = await first();
      for (final value in [
        null,
        {'appointments': []},
        AppointmentsBackendFixture.detail(id: 22),
        AppointmentsBackendFixture.detail(main: 17),
        {'appointments': 'invalid'},
      ]) {
        api.details = value;
        final response = await repo.getDetails(original);
        expect(response.isLeft(), isTrue);
        if (value == null) {
          expect(
            response.fold((f) => (f as ServerFailure).errorCode, (_) => null),
            ServerErrorCode.notFound,
          );
        }
      }
    },
  );

  test(
    'empty calendar is valid, malformed data never populates the cache and retry works',
    () async {
      for (final rows in [
        [AppointmentsBackendFixture.event(start: '2027-02-29 10:00:00')],
        [AppointmentsBackendFixture.event(id: 0)],
        [
          AppointmentsBackendFixture.event(),
          AppointmentsBackendFixture.event(),
        ],
        [AppointmentsBackendFixture.event()..['service'] = false],
      ]) {
        api.events = rows;
        expect((await repo.getList()).isLeft(), isTrue);
      }
      api.events = [];
      expect((await repo.getList()).toOption().toNullable(), isEmpty);
    },
  );

  test(
    'both views share refresh results and retain data after a temporary failure',
    () async {
      final bloc = getIt<AppointmentsBloc>();
      addTearDown(bloc.close);
      bloc.add(AppointmentsStarted(authenticated: true));
      await pumpEventQueue();
      bloc.add(AppointmentsListRequested());
      await pumpEventQueue();
      expect(bloc.state.today, DateTime.utc(2027, 3, 1));
      expect(bloc.state.day.data!.single.id, '21');
      bloc.add(AppointmentsMonthChanged(1));
      await pumpEventQueue();
      bloc.add(AppointmentsMonthChanged(-1));
      await pumpEventQueue();
      expect(requests, hasLength(2));
      api.events = [AppointmentsBackendFixture.event(id: 45)];
      bloc.add(AppointmentsRefreshRequested());
      await pumpEventQueue();
      expect(bloc.state.list.data!.single.id, '45');
      expect(bloc.state.day.data!.single.id, '45');
      api.calendarStatus = 503;
      bloc.add(AppointmentsListRequested(refresh: true));
      await pumpEventQueue();
      expect(bloc.state.list.failure, isNotNull);
      expect(bloc.state.list.data!.single.id, '45');
      api.calendarStatus = 200;
      api.events = [];
      bloc.add(AppointmentsListRequested(refresh: true));
      await pumpEventQueue();
      expect(bloc.state.calendar.data!.days, isEmpty);
      expect(bloc.state.day.data, isEmpty);
      expect(bloc.state.list.data, isEmpty);
      expect(requests, hasLength(8));
    },
  );

  test(
    'a role change on refresh clears both views and invalidates previous selections',
    () async {
      final bloc = getIt<AppointmentsBloc>();
      addTearDown(bloc.close);
      bloc.add(AppointmentsStarted(authenticated: true));
      await pumpEventQueue();
      bloc.add(AppointmentsListRequested());
      await pumpEventQueue();
      final event = bloc.state.list.data!.single;
      fixture.session.account.overview = const AccountOverview(
        name: 'Fixture',
        email: 'test@example.com',
        roles: {'HR'},
      );
      bloc.add(AppointmentsRefreshRequested());
      await pumpEventQueue();
      expect(bloc.state.list.data, isNull);
      expect(bloc.state.day.data, isNull);
      expect(bloc.state.calendar.data, isNull);
      expect((await bloc.details(event)).isLeft(), isTrue);
      expect(requests, hasLength(2));
    },
  );

  test('guest and disallowed roles never send calendar requests', () async {
    fixture.session.account.overview = const AccountOverview(
      name: 'Fixture',
      email: 'test@example.com',
      roles: {'HR'},
    );
    expect((await repo.getList()).isLeft(), isTrue);
    await fixture.session.auth.signOut();
    expect((await getIt<AppointmentsRepository>().getList()).isLeft(), isTrue);
    expect(requests, isEmpty);
  });

  test(
    '401 expires the session and prevents further detail requests',
    () async {
      final event = await first();
      api.detailStatus = 401;
      expect((await repo.getDetails(event)).isLeft(), isTrue);
      expect(fixture.session.auth.state, AuthStatus.unauthenticated);
      await repo.getDetails(event);
      expect(requests, hasLength(3));
    },
  );

  test(
    'a session change discards late details, cached events and selection',
    () async {
      final event = await first();
      final pending = Completer<ResponseBody>();
      final started = Completer<void>();
      fixture.content.handler = (_) {
        started.complete();
        return pending.future;
      };
      final result = repo.getDetails(event);
      await started.future;
      await fixture.session.auth.signOut();
      await fixture.session.auth.signIn(
        const SessionTokens(accessToken: 'fixture-next'),
      );
      pending.complete(ContentFixtureAdapter.json({'data': api.details}));
      expect((await result).isLeft(), isTrue);
      expect((await repo.getList()).isLeft(), isTrue);
      expect(
        (await getIt<AppointmentsRepository>().getDetails(event)).isLeft(),
        isTrue,
      );
      expect(requests, hasLength(3));
    },
  );
}
