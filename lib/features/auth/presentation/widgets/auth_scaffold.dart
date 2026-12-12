import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'auth_header.dart';

/// Shared native-safe, keyboard-aware auth layout. Brand UI stays bounded on
/// tablets; tall content and large text remain scrollable.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.body,
    required this.footer,
    required this.onBack,
    this.pinFooterToBottom = true,
    super.key,
  });

  final Widget body;
  final Widget footer;
  final VoidCallback onBack;
  final bool pinFooterToBottom;

  @override
  Widget build(BuildContext context) {
    final overlay = context.theme.brightness == Brightness.light
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
        statusBarColor: context.colors.blackAlpha0,
        systemNavigationBarColor: context.colors.surface,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: context.colors.surface,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        // SafeArea keeps the status bar outside the scrollable;
                        // reserve only the remaining reference header spacing.
                        SizedBox(
                          height: math.max(
                            0,
                            35.5.hMax - MediaQuery.viewPaddingOf(context).top,
                          ),
                        ),
                        AuthHeader(onBack: onBack),
                        body,
                      ],
                    ),
                  ),
                  if (pinFooterToBottom)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: footer,
                      ),
                    )
                  else
                    SliverToBoxAdapter(child: footer),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
