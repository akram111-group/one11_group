import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/features/applications/data/repositories/application_files.dart';
import 'package:one11_group/features/appointments/data/services/appointments_clock.dart';
import 'package:one11_group/features/appointments/domain/entities/appointment_schedule.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/features/support/presentation/screens/support_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/appointments_backend_fixture.dart';
import '../integration_test/fixtures/appointments_fixture.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

class _DocumentPicker extends Fake implements ApplicationFilePicker {
  @override
  Future<ApplicationFile?> pick({int maxBytes = ApplicationFile.limit}) async {
    expect(maxBytes, 1048576);
    return ApplicationFile(
      'sample.pdf',
      Uint8List.fromList([37, 80, 68, 70, 45, 49]),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (const bool.fromEnvironment('SAVE_APPOINTMENT_PREVIEWS')) {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      // Flutter's host test renderer lacks platform fallback for Arabic.
      const fallback = String.fromEnvironment('ARABIC_PREVIEW_FONT');
      if (fallback.isNotEmpty) {
        final font = await File(fallback).readAsBytes();
        await (FontLoader(
          'Nunito',
        )..addFont(Future.value(ByteData.sublistView(font)))).load();
      }
    }
    await loadAuthFonts();
  });
  late HomeFixtureAdapter http;
  final json = HomeFixtureAdapter.json;
  late Future<ResponseBody> Function() post;
  late bool unavailable;
  late GlobalKey preview;
  Finder key(String id) => find.byKey(ValueKey(id));
  Iterable<RequestOptions> writes() =>
      http.requests.where((r) => r.method != 'GET');
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    unavailable = false;
    post = () async => json({'success': true, 'app_main_id': 'TEST-8125'});
    final calendar = AppointmentsBackendFixture()..events = [];
    http = HomeFixtureAdapter()
      ..handler = (r) async {
        switch (r.path) {
          case 'profile':
            return json({
              'data': {
                'id': 101,
                'name': 'Alex',
                'lastName': 'Test',
                'email': 'alex@example.org',
                'areaCode': '+971',
                'mobile': '500000001',
                'roles': [
                  {'name': 'Client'},
                ],
              },
            });
          case 'appointment-form':
            return unavailable
                ? json({}, status: 503)
                : json({
                    'services': [
                      {'id': 8, 'name': 'Immigration', 'slug': 'immigration'},
                      {
                        'id': 49,
                        'name': 'Biometrics',
                        'slug': 'saint-kitts-and-nevis-biometrics',
                      },
                    ],
                    'countryCodes': [
                      {
                        'name': 'UAE',
                        'alpha2Code': 'AE',
                        'callingCodes': '971',
                      },
                      {
                        'name': 'Virgin Islands',
                        'alpha2Code': 'VI',
                        'callingCodes': '1 340',
                      },
                    ],
                  });
          case 'service-form/upload-limits':
            return json({'max_upload_size_bytes': 1048576});
          case 'service-form':
            return post();
          default:
            return calendar.respond(r);
        }
      };
  });
  tearDown(resetInjection);
  Future<void> tap(WidgetTester tester, Finder item) async {
    await Scrollable.ensureVisible(tester.element(item), alignment: .45);
    await tester.pumpAndSettle();
    await tester.tap(item);
    await tester.pumpAndSettle();
  }

  Future<void> open(
    WidgetTester tester, {
    bool arabic = false,
    bool list = false,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = arabic
        ? const Size(320, 568)
        : const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    preview = await pumpAuthApp(
      tester,
      route: HomeRoute(children: [AppointmentsRoute()]),
      language: arabic ? LanguageEnum.arabic : LanguageEnum.english,
      theme: arabic ? ThemeMode.dark : ThemeMode.light,
      catalogueFixtures: false,
      afterInjection: () async {
        getIt<Dio>().httpClientAdapter = http;
        await getIt.unregister<AppointmentsClock>();
        getIt.registerSingleton<AppointmentsClock>(
          AppointmentsFixtureClock()..date = DateTime.utc(2027, 3, 1, 4),
        );
        await getIt.unregister<ApplicationFilePicker>();
        getIt.registerSingleton<ApplicationFilePicker>(_DocumentPicker());
        await getIt<AuthBloc>().signIn(
          const SessionTokens(accessToken: 'fixture-only'),
        );
      },
    );
    await tester.runAsync(
      () => precacheImage(
        Assets.icons.png.scheduleColumns.provider(),
        tester.element(key('appointments-book')),
      ),
    );
    if (list) await tap(tester, key('appointments-list-tab'));
    await tap(tester, key('appointments-book'));
  }

  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('SAVE_APPOINTMENT_PREVIEWS')) return;
    await tester.runAsync(() async {
      final boundary =
          preview.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('tmp/appointments-review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> fill(
    WidgetTester tester, {
    String service = 'Immigration',
  }) async {
    await tap(tester, key('schedule-service'));
    await tester.enterText(key('selection-search'), service.substring(0, 3));
    await tester.pumpAndSettle();
    await tap(tester, find.text(service));
    await tap(tester, key('schedule-time'));
    final local = MaterialLocalizations.of(
      tester.element(find.byType(TimePickerDialog)),
    );
    await tap(tester, find.text(local.okButtonLabel));
  }

  for (final arabic in [false, true]) {
    testWidgets(
      'clock shows both periods on a 24-hour device, Arabic=$arabic',
      (tester) async {
        final dispatcher = tester.binding.platformDispatcher;
        dispatcher.alwaysUse24HourFormatTestValue = true;
        addTearDown(dispatcher.clearAlwaysUse24HourTestValue);
        await open(tester, arabic: arabic);
        await tap(tester, key('schedule-time'));
        final picker = find.byType(TimePickerDialog);
        final local = MaterialLocalizations.of(tester.element(picker));
        expect(find.text(local.anteMeridiemAbbreviation), findsOneWidget);
        expect(find.text(local.postMeridiemAbbreviation), findsOneWidget);
        await capture(tester, arabic ? 'clock-ar' : 'clock-en');
        await tap(tester, find.text(local.okButtonLabel));
        final morning = local.formatTimeOfDay(
          const TimeOfDay(hour: 10, minute: 0),
        );
        expect(find.text(morning), findsOneWidget);
        await tap(tester, key('schedule-time'));
        await tap(tester, find.text(local.postMeridiemAbbreviation));
        await tap(tester, find.text(local.cancelButtonLabel));
        expect(find.text(morning), findsOneWidget);
        expect(writes(), isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'afternoon clock entry preserves minutes in the service request',
    (tester) async {
      await open(tester);
      await fill(tester);
      await tap(tester, key('schedule-time'));
      final picker = find.byType(TimePickerDialog);
      final local = MaterialLocalizations.of(tester.element(picker));
      await tap(tester, find.text('PM'));
      await tap(tester, find.byIcon(Icons.keyboard_outlined));
      final fields = find.descendant(
        of: picker,
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, '3');
      await tester.enterText(fields.last, '25');
      await tester.pumpAndSettle();
      await capture(tester, 'clock-input');
      await tap(tester, find.text(local.okButtonLabel));
      expect(find.text('3:25 PM'), findsOneWidget);
      await tap(tester, key('schedule-send'));
      final form = writes().single.data as FormData;
      expect(Map.fromEntries(form.fields)['time'], '15:25');
    },
  );

  testWidgets(
    'new service request from Calendar needs no linked application, returns reference and reloads',
    (tester) async {
      await open(tester);
      expect(find.text('Schedule an Appointment'), findsOneWidget);
      await capture(tester, 'schedule-en');
      await tap(tester, key('schedule-send'));
      expect(writes(), isEmpty);
      await tap(tester, key('schedule-physical'));
      await tester.enterText(key('schedule-location'), 'Dubai');
      await fill(tester);
      await tap(tester, key('schedule-document'));
      expect(find.text('sample.pdf'), findsOneWidget);
      await tester.enterText(key('schedule-notes'), 'Please call first.');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Select a service and complete'),
        findsNothing,
      );
      await capture(tester, 'schedule-fields');
      await tap(tester, key('schedule-send'));
      final request = writes().single;
      expect(request.path, 'service-form');
      expect(request.method, 'POST');
      expect(request.headers.containsKey('Authorization'), isFalse);
      final form = request.data as FormData;
      expect(Map.fromEntries(form.fields), {
        'service_id': '8',
        'isappointment': '1',
        'app_type': 'indiv',
        'firstName': 'Alex',
        'lastName': 'Test',
        'email': 'alex@example.org',
        'countryCode': '971',
        'mobile': '500000001',
        'date': '2027-03-01',
        'time': '10:00',
        'contact_method': 'physical',
        'location': 'Dubai',
        'additionalInformation': 'Please call first.',
      });
      expect(form.files.single.key, 'document');
      expect(form.files.single.value.filename, 'sample.pdf');
      expect(find.text('TEST-8125'), findsOneWidget);
      await capture(tester, 'submitted-en');
      await tap(tester, key('schedule-view'));
      expect(key('appointments-book'), findsOneWidget);
      expect(http.requests.where((r) => r.path == 'calendar'), hasLength(2));
      expect(http.requests.where((r) => r.path == 'applications'), isEmpty);
    },
  );

  testWidgets('Arabic compact dark list to phone request and confirmation', (
    tester,
  ) async {
    await open(tester, arabic: true, list: true);
    await capture(tester, 'schedule-ar');
    await tap(tester, key('schedule-phone'));
    await fill(tester);
    await tap(tester, key('schedule-send'));
    expect(find.text('TEST-8125'), findsOneWidget);
    await capture(tester, 'submitted-ar');
    final form = writes().single.data as FormData;
    expect(Map.fromEntries(form.fields)['contact_method'], 'phone');
    expect(form.files, isEmpty);
    await tap(tester, key('schedule-view'));
    expect(key('appointments-book'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'invalid contact, rejection, retry and lost acknowledgement never duplicate a request',
    (tester) async {
      await open(tester);
      await fill(tester, service: 'Biometrics');
      await tester.enterText(key('schedule-mobile'), '500000099');
      await tap(tester, key('schedule-send'));
      expect(writes(), isEmpty);
      await tester.enterText(key('schedule-mobile'), '500000001');
      post = () async => json({
        'errors': {
          'time': ['Choose another time.'],
        },
      }, status: 422);
      await tap(tester, key('schedule-send'));
      expect(find.text('Choose another time.'), findsOneWidget);
      final pending = Completer<ResponseBody>();
      post = () => pending.future;
      await tester.tap(key('schedule-send'));
      await tester.tap(key('schedule-send'));
      await tester.pump(const Duration(milliseconds: 250));
      expect(writes(), hasLength(2));
      pending.complete(json({'success': true}));
      await tester.pumpAndSettle();
      expect(key('schedule-send'), findsNothing);
      expect(find.textContaining('Check your email'), findsOneWidget);
      final keys = writes()
          .map(
            (r) =>
                Map.fromEntries((r.data as FormData).fields)['submission_key'],
          )
          .toSet();
      expect(keys.single, hasLength(64));
    },
  );
  testWidgets(
    'support opens above the scheduling form and back preserves the draft',
    (tester) async {
      await open(tester);
      await tap(tester, key('schedule-service'));
      await tap(tester, find.text('Immigration'));
      await tap(tester, find.byTooltip('Support'));
      expect(find.byType(SupportScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Immigration'), findsOneWidget);
      expect(writes(), isEmpty);
    },
  );

  testWidgets(
    'virtual request omits optional and in-person fields and a server failure blocks resending',
    (tester) async {
      await open(tester);
      await tap(tester, key('schedule-physical'));
      await tester.enterText(key('schedule-location'), 'Office A');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await tap(tester, key('schedule-virtual'));
      await fill(tester);
      post = () async => json({}, status: 503);
      await tap(tester, key('schedule-send'));
      final form = writes().single.data as FormData;
      final fields = Map.fromEntries(form.fields);
      expect(fields['contact_method'], 'virtual');
      expect(fields.containsKey('location'), isFalse);
      expect(fields.containsKey('additionalInformation'), isFalse);
      expect(form.files, isEmpty);
      expect(key('schedule-send'), findsNothing);
      expect(find.textContaining('Check your email'), findsOneWidget);
    },
  );

  testWidgets('short landscape keyboard keeps the active field scrollable', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, key('schedule-service'));
    await tap(tester, find.text('Immigration'));
    tester.view.physicalSize = const Size(568, 320);
    tester.view.viewInsets = const FakeViewPadding(bottom: 180);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    await tap(tester, key('schedule-first'));
    expect(tester.takeException(), isNull);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(key('schedule-send'), findsOneWidget);
    expect(writes(), isEmpty);
  });

  testWidgets('options retry and sign-out clear the form', (tester) async {
    unavailable = true;
    await open(tester);
    expect(key('schedule-agent'), findsOneWidget);
    expect(
      http.requests.where(
        (r) =>
            r.path == 'appointment-form' ||
            r.path == 'service-form/upload-limits',
      ),
      isEmpty,
    );
    await tap(tester, key('schedule-service'));
    unavailable = false;
    await tap(tester, find.text('Try again'));
    await tap(tester, find.text('Immigration'));
    expect(key('schedule-form'), findsOneWidget);
    await tap(tester, key('schedule-country'));
    await tester.enterText(key('selection-search'), '1340');
    await tester.pumpAndSettle();
    expect(find.textContaining('Virgin Islands'), findsOneWidget);
    await tap(tester, find.textContaining('Virgin Islands'));
    await getIt<AuthBloc>().signOut();
    await tester.pumpAndSettle();
    expect(key('schedule-form'), findsNothing);
    expect(find.text('alex@example.org'), findsNothing);
    expect(writes(), isEmpty);
  });
  test(
    'UAE office time excludes weekends, past times and after-hours minutes',
    () {
      final now = DateTime.utc(2027, 3, 1, 5);
      bool valid(int day, int hour, int minute) => ScheduleRequest.validTime(
        DateTime.utc(2027, 3, day, hour, minute),
        now,
      );
      expect(valid(1, 9, 0), isFalse);
      expect(valid(1, 9, 1), isTrue);
      expect(valid(1, 18, 0), isTrue);
      expect(valid(1, 18, 1), isFalse);
      expect(valid(6, 10, 0), isFalse);
    },
  );
}
