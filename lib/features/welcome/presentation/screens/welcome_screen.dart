import 'dart:math' as math;
import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../injection.dart';
import '../../../../core/theme/dimensions.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../widgets/welcome_branding.dart';
import '../widgets/welcome_service_collage.dart';

/// Source artwork with the user-approved automatic transition to Home.
@RoutePage()
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with AutoRouteAwareStateMixin<WelcomeScreen>, WidgetsBindingObserver {
  Timer? _timer;
  bool _leaving = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _start() {
    _timer?.cancel();
    if (_leaving) return;
    _timer = Timer(const Duration(seconds: 3), () {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (!mounted ||
          ModalRoute.of(context)?.isCurrent != true ||
          (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
        return;
      }
      _leaving = true;
      unawaited(context.router.replace(const HomeRoute()));
    });
  }

  @override
  void didPush() => _start();
  @override
  void didPopNext() => _start();
  @override
  void didPushNext() => _timer?.cancel();
  @override
  void didPop() => _timer?.cancel();
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        ModalRoute.of(context)?.isCurrent == true) {
      _start();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: AppSystemUi.forSurface(context.colors.gold500),
    child: Scaffold(
      backgroundColor: context.colors.gold500,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (_leaving ||
              ModalRoute.of(context)?.isCurrent != true ||
              getIt<AuthBloc>().state == AuthStatus.authenticated) {
            return;
          }
          _timer?.cancel();
          context.router.push(SignInRoute());
        },
        child: LayoutBuilder(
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
    ),
  );
}
