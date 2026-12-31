import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/features/notifications/data/inbox_item.dart';
import 'package:one11_group/features/notifications/presentation/push_alerts.dart';

const receipt = '7c9e6679-7425-40de-944b-e07fc1f90ae7';
const application = '/portal/application-management/application/42';

void main() {
  // General FCM payloads have no type. Multiple events share the same link.
  for (final (link, target, id, slug) in [
    (application, NotificationTarget.application, '42', null),
    (
      '$application/show-tasks',
      NotificationTarget.applicationTasks,
      '42',
      null,
    ),
    (
      '/portal/appointment-management',
      NotificationTarget.appointments,
      null,
      null,
    ),
    (
      '/community/investors-club?tab=announcements',
      NotificationTarget.community,
      null,
      'investors-club',
    ),
    ('/community?tab=announcements', NotificationTarget.community, null, null),
    ('/portal/assigned-notifications', NotificationTarget.assigned, null, null),
    for (final path in [
      '/portal/application-management/application-approval/42',
      '/portal/client-letters',
      '/portal/user-management/57-Jane',
      '/portal/price-requests',
      '/portal/shipments-management',
      '/portal/hr/leave-balance',
      '/portal/hr/employee-letters',
      '/portal',
      'https://example.invalid$application',
      '//example.invalid/community',
      '$application/show-tasks/extra',
      '/community/../private',
      '/community/a%2Fb',
      '/portal/application-management/application/0',
    ])
      (path, NotificationTarget.latest, null, null),
  ]) {
    test('general alert and local tap resolve $link', () {
      final message = RemoteMessage(
        notification: const RemoteNotification(
          title: 'Update',
          body: 'Example',
        ),
        data: {
          'scope': 'general',
          'notification_id': receipt,
          'link': link,
          'appointment_id':
              '99', // Legacy fields cannot override a general link.
        },
      );
      final alert = PushAlert.fromMessage(message)!;
      expect(PushAlert.fromMessage(message, background: true), isNull);
      expect(alert.destination.payload, isNot(contains('/')));
      final local = PushDestination.decode(alert.destination.payload)!;
      for (final destination in [alert.destination, local]) {
        expect(destination.target, target);
        expect(destination.generalId, receipt);
        expect(destination.id, id);
        expect(destination.slug, slug);
      }
    });
  }

  test('latest and grouped items use their own row for read tracking', () {
    for (final feed in [InboxFeed.latest, InboxFeed.grouped]) {
      for (final nested in [true, false]) {
        final item = InboxItem.parse({
          'id': receipt,
          if (!nested) 'link': '$application/show-tasks',
          'data': {
            'message': 'Update',
            if (nested) 'link': '$application/show-tasks',
            'notification_id': receipt,
          },
        }, feed);
        expect(item.id, receipt);
        expect(item.destination.target, NotificationTarget.applicationTasks);
        expect(item.destination.id, '42');
        expect(item.destination.generalId, isNull);
      }
    }
  });

  test('invalid receipts and incompatible local tap fields are rejected', () {
    final target = PushDestination.fromData({
      'scope': 'general',
      'link': application,
      'notification_id': '42',
    });
    expect(target.target, NotificationTarget.application);
    expect(target.generalId, isNull);
    for (final invalid in [
      'chat|$receipt',
      'application:42|123',
      'community:@../bad',
      'assigned:$receipt|$receipt',
      'latest|$receipt|$receipt',
      'applicationTasks:0',
    ]) {
      expect(PushDestination.decode(invalid), isNull);
    }
  });

  test('chat examples stay separate from general read tracking', () {
    for (final type in [
      'message',
      'mention',
      'reaction',
      'group_added',
      'channel_added',
      'contact_request',
      'contact_request_approved',
    ]) {
      final contacts = type.startsWith('contact_request');
      final destination = PushDestination.fromData({
        'type': type,
        'notification_id': '01JABCDEFGHJKMNPQRSTVWXYZ0',
        'conversation_id': contacts ? 'null' : '45',
        'contact_requests': contacts ? '1' : '',
      });
      expect(destination, PushDestination.chat);
      expect(destination.generalId, isNull);
    }
  });
}
