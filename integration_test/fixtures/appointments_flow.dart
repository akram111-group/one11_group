import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'appointments_backend_fixture.dart';
import 'home_reference_fixture.dart';

Future<void> exerciseAppointments(
  WidgetTester tester,
  HomeReferenceFixture session,
  AppointmentsBackendFixture api, {
  required bool arabic,
}) async {
  Finder key(String name) => find.byKey(ValueKey(name));
  Future<void> tap(String name) async {
    final target = key(name);
    await Scrollable.ensureVisible(tester.element(target), alignment: .45);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  await tap('home-shortcut-calendar');
  expect(key('appointments-dot-1'), findsOneWidget);
  expect(find.text(arabic ? 'خدمة تجريبية' : 'Sample Service'), findsOneWidget);
  await tap('appointment-item-21');
  expect(key('appointment-details'), findsOneWidget);
  expect(find.text(arabic ? 'مؤكد' : 'Confirmed'), findsOneWidget);
  expect(find.text('Fixture Advisor'), findsOneWidget);
  expect(find.textContaining('private@example.invalid'), findsNothing);
  expect(find.text('#10001'), findsOneWidget);
  await tap('appointment-details-close');
  final calendarScroll = find
      .descendant(
        of: find.byKey(const PageStorageKey('appointments-scroll')),
        matching: find.byType(Scrollable),
      )
      .first;
  tester.state<ScrollableState>(calendarScroll).position.jumpTo(0);
  await tester.pumpAndSettle();
  await tap('appointments-list-tab');
  expect(key('appointments-upcoming-group'), findsOneWidget);
  api.details = null;
  await tap('appointment-item-21');
  expect(
    find.textContaining(
      arabic
          ? 'تفاصيل الموعد غير متاحة'
          : 'Appointment details are unavailable',
    ),
    findsOneWidget,
  );
  await tap('appointment-details-close');
  api.detailStatus = 503;
  await tap('appointment-item-21');
  expect(find.byType(BaseErrorWidget), findsOneWidget);
  api.detailStatus = 200;
  api.details = AppointmentsBackendFixture.detail();
  final retry = find.descendant(
    of: find.byType(BaseErrorWidget),
    matching: find.byType(ElevatedButton),
  );
  await tester.ensureVisible(retry);
  await tester.pumpAndSettle();
  await tester.tap(retry);
  await tester.pumpAndSettle();
  expect(find.text('Fixture Advisor'), findsOneWidget);
  expect(
    session.content.requests.where((r) => r.path == 'calendar'),
    hasLength(1),
  );
  expect(
    session.content.requests.where((r) => r.path == 'appointment-details'),
    hasLength(4),
  );
  await session.session.auth.signOut();
  await tester.pumpAndSettle();
  expect(find.text('Fixture Advisor'), findsNothing);
  expect(key('appointment-item-21'), findsNothing);
  expect(tester.takeException(), isNull);
}
