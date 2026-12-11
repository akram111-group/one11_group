import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/dimensions.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../widgets/welcome_branding.dart';
import '../widgets/welcome_service_collage.dart';

/// Brand introduction. The source frame has no actions or timed navigation.
/// Startup/session routing can be connected when that flow is specified.
@RoutePage()
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: context.colors.blackAlpha0,
      systemNavigationBarColor: context.colors.gold500,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ),
    child: Scaffold(
      backgroundColor: context.colors.gold500,
      body: LayoutBuilder(
        builder: (context, viewport) => Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: LayoutBuilder(
              builder: (context, content) {
                final scale = content.maxWidth / AppDimens.designWidth;
                final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
                final availableHeight = viewport.maxHeight - bottomInset;
                final collageHeight = math.min(
                  462 * scale,
                  availableHeight * 462 / AppDimens.designHeight,
                );
                final brandingHeight = math.max(
                  280 * scale,
                  availableHeight - collageHeight,
                );
                return SingleChildScrollView(
                  child: Padding(
                    padding: EdgeInsets.only(bottom: bottomInset),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        WelcomeServiceCollage(
                          scale: scale,
                          height: collageHeight,
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: brandingHeight,
                          ),
                          child: WelcomeBranding(scale: scale),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}
