import 'dart:async';
import 'package:flutter/widgets.dart';

/// Rebuild only while throttled, preserving form state and cancelling on dispose.
class RegistrationCooldown extends StatefulWidget {
  const RegistrationCooldown({
    required this.until,
    required this.builder,
    super.key,
  });
  final DateTime? until;
  final Widget Function(BuildContext context, int seconds) builder;

  @override
  State<RegistrationCooldown> createState() => _RegistrationCooldownState();
}

class _RegistrationCooldownState extends State<RegistrationCooldown> {
  Timer? _timer;
  int get seconds {
    final ms = widget.until?.difference(DateTime.now()).inMilliseconds ?? 0;
    return ms > 0 ? (ms / 1000).ceil() : 0;
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(RegistrationCooldown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.until != widget.until) _start();
  }

  void _start() {
    _timer?.cancel();
    if (seconds > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (seconds == 0) timer.cancel();
        setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, seconds);
}
