/// Transient API input. Never persist this value or include it in diagnostics.
class SafetyBoxPin {
  SafetyBoxPin(this.value) {
    if (!RegExp(r'^[0-9]{4}$').hasMatch(value)) {
      throw ArgumentError('A PIN must contain four digits.');
    }
  }
  final String value;
  @override
  String toString() => 'SafetyBoxPin(redacted)';
}
