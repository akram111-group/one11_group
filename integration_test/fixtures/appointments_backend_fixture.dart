import 'package:dio/dio.dart';
import 'package:one11_group/features/appointments/data/services/appointments_clock.dart';
import 'package:one11_group/injection.dart';
import 'appointments_fixture.dart';
import 'content_backend_fixture.dart';
import 'home_reference_fixture.dart';

class AppointmentsBackendFixture {
  static Map<String, Object?> event({
    int id = 21,
    int? main = 10001,
    int? sub,
    String start = '2027-03-01 10:00:00',
  }) => {
    'title': main != null ? '| #$main' : '| Appointment',
    'service': {'en_name': 'Sample Service', 'ar_name': 'خدمة تجريبية'},
    'appMainId': main,
    'appSubId': sub,
    'appointmentId': id,
    'start': start,
    'end': start.split(' ').first,
    'status': 'pending',
    'hasApplication': main != null || sub != null,
  };

  static Map<String, Object?> detail({
    int id = 21,
    int main = 10001,
    int? sub,
  }) => {
    'id': 31,
    'app_main_id': main,
    'app_sub_id': sub,
    'appointments': [
      {
        'id': id,
        'date': '2027-03-01',
        'time': '10:00:00',
        'status': 'confirmed',
        'company_user': {
          'name': 'Fixture Advisor',
          'email': 'private@example.invalid',
        },
      },
    ],
    'service': {'id': 4, 'en_name': 'Sample Service'},
  };

  List<Map<String, Object?>> events = [event()];
  static Map<String, Object?> direct({int id = 62}) => {
    'id': id,
    'application_id': null,
    'user_id': 101,
    'date': '2027-03-02',
    'time': '15:25:00',
    'type': 'Virtual',
    'status': 'pending',
    'company_id': null,
  };

  List<Map<String, Object?>> directRows = [];
  int clientId = 101, directStatus = 200;
  Object? details = detail();
  int calendarStatus = 200, detailStatus = 200;
  Future<ResponseBody> respond(RequestOptions request) async {
    switch (request.path) {
      case 'all-applications-appointment':
        return ContentFixtureAdapter.json({
          'data': {'id': clientId, 'appointments': directRows},
        }, status: directStatus);
      case 'calendar':
        return ContentFixtureAdapter.json({
          'data': events,
        }, status: calendarStatus);
      case 'appointment-details':
        return ContentFixtureAdapter.json({
          'data': details,
        }, status: detailStatus);
      case 'user-community/browse':
        return ContentFixtureAdapter.json({
          'data': {'joined_community_ids': [], 'communities': []},
        });
      default:
        return ContentFixtureAdapter.json({}, status: 404);
    }
  }

  Future<void> install(HomeReferenceFixture session) async {
    session.content.handler = respond;
    await getIt.unregister<AppointmentsClock>();
    getIt.registerSingleton<AppointmentsClock>(
      AppointmentsFixtureClock()..date = DateTime.utc(2027, 2, 28, 21),
    );
  }
}
