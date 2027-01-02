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

  static AppointmentFormat? _format(Object? type) =>
      switch (type is String ? type.trim().toLowerCase() : null) {
        'virtual' => AppointmentFormat.videoCall,
        'physical' => AppointmentFormat.officeVisit,
        'phone' => AppointmentFormat.phoneCall,
        _ => null,
      };

  static (String, int?) _agent(Map row) {
    final user = row['company_user'];
    if (user is! Map || user['name'] is! String) return ('', null);
    final name = _text(user['name']);
    if (name.isEmpty) return ('', null);
    final rawId = user['id'] ?? row['company_id'];
    if (rawId == null) return (name, null);
    try {
      final id = _id(rawId);
      if (row['company_id'] != null && _id(row['company_id']) != id) {
        return ('', null);
      }
      return (name, id);
    } on FormatException {
      // A display name alone is insufficient for a reschedule request.
      return (name, null);
    }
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
      final (advisor, _) = _agent(row);
      events.add(
        Appointment(
          id: id.toString(),
          advisor: advisor,
          format: _format(row['type']),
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

  /// The client payload also contains nested applications and user profiles.
  /// Only its top-level, client-owned appointments belong in the direct feed.
  static ({List<Appointment> items, bool partial}) withDirect(
    List<Appointment> calendar,
    Object? data,
    int clientId,
  ) {
    if (data is! Map ||
        _id(data['id']) != clientId ||
        data['appointments'] is! List) {
      throw const FormatException('Invalid client appointment feed');
    }
    final events = {for (final event in calendar) event.id: event};
    var partial = false;
    for (final row in data['appointments'] as List) {
      try {
        if (row is! Map || _id(row['user_id']) != clientId) {
          partial = true;
          continue;
        }
        if (row['application_id'] != null) continue;
        final id = _id(row['id']).toString();
        final existing = events[id];
        // A linked calendar event is authoritative for its application reference.
        if (existing?.linked == true) continue;
        final (name, ar) = _service(row['service']);
        final (agent, _) = _agent(row);
        final status = _text(row['status']);
        events[id] = Appointment(
          id: id,
          title: name.isNotEmpty ? name : existing?.title ?? ar,
          arabicTitle: ar.isNotEmpty ? ar : existing?.arabicTitle ?? '',
          startsAtUtc: _start('${_text(row['date'])} ${_text(row['time'])}'),
          utcOffsetMinutes: AppointmentDates.officeOffset.inMinutes,
          format: _format(row['type']) ?? existing?.format,
          advisor: agent.isNotEmpty ? agent : existing?.advisor ?? '',
          status: status.isNotEmpty ? status : existing?.status ?? '',
        );
      } on FormatException {
        // One malformed request must not hide other valid appointments.
        partial = true;
      }
    }
    return (
      items: List<Appointment>.unmodifiable(events.values),
      partial: partial,
    );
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
    final (advisor, advisorId) = _agent(row);
    final status = _text(row['status']);
    return Appointment(
      id: event.id,
      advisorId: advisorId,
      format: _format(row['type']) ?? event.format,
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
