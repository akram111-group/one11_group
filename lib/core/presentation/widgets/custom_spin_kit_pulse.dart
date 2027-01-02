import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

class CustomSpinKitPulse extends StatelessWidget {
  const CustomSpinKitPulse({super.key});

  /// Preserve the image's own layout until the first decoded frame is ready.
  static Widget imageFrame(
    BuildContext context,
    Widget child,
    int? frame,
    bool synchronous,
  ) {
    if (synchronous || frame != null) return child;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        child,
        const Positioned.fill(child: CustomSpinKitPulse()),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colors.surfaceContainerHighest,
      child: MediaQuery.disableAnimationsOf(context)
          ? Center(
              child: Icon(
                Icons.image_outlined,
                size: 24,
                color: colors.onSurfaceVariant,
              ),
            )
          : SpinKitPulse(size: 24, color: colors.onSurfaceVariant),
    );
  }
}
