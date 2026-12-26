import '../../domain/entities/appointment.dart';

/// Only the fields used on the appointment screens leave the data layer.
abstract final class AppointmentModel {
  static int _id(Object? value) {
    final id = value is int
        ? value
        : value is String
        ? int.tryParse(value)
        : null;
    if (id == null || id <= 0) {
      throw const FormatException('Invalid appointment identifier');
    }
    return id;
  }

  // Preserve the exact application reference (including leading zeros).
  // Appointment IDs and application database IDs remain positive integers.
  static final _referencePattern = RegExp(
    r'^[a-zA-Z0-9]+(?:[-_][a-zA-Z0-9]+)*$',
  );

  static String _reference(Object? value) {
    if (value is int) return _id(value).toString();
    if (value is String) {
      final code = value.trim();
      if (code.length <= 128 &&
          _referencePattern.hasMatch(code) &&
          code.contains(RegExp('[0-9]')) &&
          !RegExp(r'^0+$').hasMatch(code)) {
        return code;
      }
    }
    throw const FormatException('Invalid application reference');
  }

  static String _text(Object? value) {
    if (value == null) return '';
    if (value is! String) {
      throw const FormatException('Invalid appointment field');
    }
    final text = value.trim();
    return text == 'null' ? '' : text;
  }

  static final _wallTime = RegExp(
    r'^(\d{4})-(\d{2})-(\d{2})[ T](\d{2}):(\d{2})(?::(\d{2}))?$',
  );

  static DateTime _start(String value) {
    final match = _wallTime.firstMatch(value);
    if (match == null) throw const FormatException('Invalid appointment time');
    int part(int i) => int.parse(match[i] ?? '0');
    final date = DateTime.utc(
      part(1),
      part(2),
      part(3),
      part(4),
      part(5),
      part(6),
    );
    if (date.year != part(1) ||
        date.month != part(2) ||
        date.day != part(3) ||
        date.hour != part(4) ||
        date.minute != part(5) ||
        date.second != part(6)) {
      throw const FormatException('Invalid appointment date');
    }
    return date.subtract(AppointmentDates.officeOffset);
  }

  static (String, String) _service(Object? value) {
    if (value == null) return ('', '');
    if (value is! Map) throw const FormatException('Invalid service');
    return (_text(value['en_name']), _text(value['ar_name']));
  }

  static List<Appointment> calendar(Object? data) {
    if (data is! List) throw const FormatException('Invalid calendar');
    final events = <Appointment>[];
    final ids = <int>{};
    for (final row in data) {
      if (row is! Map || row['hasApplication'] is! bool) {
        throw const FormatException('Invalid calendar entry');
      }
      final id = _id(row['appointmentId']);
      if (!ids.add(id)) throw const FormatException('Duplicate appointment');
      final linked = row['hasApplication'] == true;
      final main = linked && row['appMainId'] != null
          ? _reference(row['appMainId'])
          : null;
      final sub = linked && row['appSubId'] != null
          ? _reference(row['appSubId'])
          : null;
      final (name, ar) = _service(row['service']);
      events.add(
        Appointment(
          id: id.toString(),
          mainId: main,
          subId: sub,
          title: name.isEmpty ? ar : name,
          arabicTitle: ar,
          status: _text(row['status']),
          startsAtUtc: _start(_text(row['start'])),
          utcOffsetMinutes: AppointmentDates.officeOffset.inMinutes,
        ),
      );
    }
    return List.unmodifiable(events);
  }

  static Appointment? details(Object? data, Appointment event) {
    if (data == null) return null;
    if (data is! Map || data['appointments'] is! List) {
      throw const FormatException('Invalid appointment details');
    }
    final appointments = data['appointments'] as List;
    if (appointments.isEmpty) return null;
    final key = event.subId != null ? 'app_sub_id' : 'app_main_id';
    if (_reference(data[key]) != (event.subId ?? event.mainId) ||
        (event.mainId != null &&
            _reference(data['app_main_id']) != event.mainId)) {
      throw const FormatException('Application mismatch');
    }
    final row = appointments.singleOrNull;
    if (row is! Map || _id(row['id']).toString() != event.id) {
      throw const FormatException('Appointment mismatch');
    }
    final (name, ar) = _service(data['service']);
    final user = row['company_user'];
    final advisor = user is Map ? _text(user['name']) : '';
    final status = _text(row['status']);
    return Appointment(
      id: event.id,
      applicationId: data['id'] == null ? null : _id(data['id']),
      mainId: event.mainId,
      subId: event.subId,
      title: name.isEmpty ? event.title : name,
      arabicTitle: ar.isEmpty ? event.arabicTitle : ar,
      startsAtUtc: _start('${_text(row['date'])} ${_text(row['time'])}'),
      utcOffsetMinutes: AppointmentDates.officeOffset.inMinutes,
      status: status.isEmpty ? event.status : status,
      advisor: advisor,
    );
  }
}
