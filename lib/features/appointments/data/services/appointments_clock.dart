import 'package:injectable/injectable.dart';

@lazySingleton
class AppointmentsClock {
  DateTime now() => DateTime.now();
}
