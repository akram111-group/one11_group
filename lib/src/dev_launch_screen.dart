import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_system_ui.dart';

/// Render the wide logo outside Android's circular system splash mask.
/// App startup runs underneath, including notification and deep link handling.
class DevLaunchScreen extends StatefulWidget {
  const DevLaunchScreen({super.key, required this.ready});

  final Future<Widget> ready;
  static const wordmark = 'assets/icons/png/launch/one11_wordmark.png';
  static const gold = Color(0xffe7bd05);

  @override
  State<DevLaunchScreen> createState() => _DevLaunchScreenState();
}

class _DevLaunchScreenState extends State<DevLaunchScreen> {
  Timer? _timer;
  bool _shown = false;

  void _onLogoReady() {
    if (_timer != null) return;
    // Count only time with the decoded logo visible, even on a slow cold start.
    _timer = Timer(const Duration(milliseconds: 1400), () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: widget.ready,
    builder: (context, snapshot) {
      if (snapshot.hasError) return ErrorWidget(snapshot.error!);
      return Stack(
        fit: StackFit.expand,
        alignment: Alignment.center,
        children: [
          snapshot.data ?? const SizedBox.shrink(),
          if (!_shown || !snapshot.hasData)
            AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppSystemUi.forSurface(DevLaunchScreen.gold),
              child: ColoredBox(
                color: DevLaunchScreen.gold,
                child: Align(
                  alignment: const Alignment(0, .0065),
                  child: FractionallySizedBox(
                    widthFactor: .68,
                    child: AspectRatio(
                      aspectRatio: 926 / 232,
                      child: Image.asset(
                        DevLaunchScreen.wordmark,
                        fit: BoxFit.contain,
                        excludeFromSemantics: true,
                        frameBuilder: (context, child, frame, _) {
                          if (frame != null) _onLogoReady();
                          return child;
                        },
                        errorBuilder: (context, error, stack) {
                          _onLogoReady();
                          return const SizedBox.shrink();
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}
