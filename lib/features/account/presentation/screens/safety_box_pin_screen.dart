import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/safety_box_pin.dart';
import '../blocs/safety_box_pin/safety_box_pin_bloc.dart';
import '../widgets/account_editor_scaffold.dart';
import '../widgets/account_pin_field.dart';
import '../widgets/account_styles.dart';
import 'account_security_screen.dart';

@RoutePage()
class SafetyBoxPinScreen extends StatelessWidget {
  const SafetyBoxPinScreen({super.key});
  @override
  Widget build(BuildContext context) => const SafetyBoxPinEditor();
}

class SafetyBoxPinEditor extends StatelessWidget {
  const SafetyBoxPinEditor({this.onCreated, super.key});
  final VoidCallback? onCreated;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<SafetyBoxPinBloc>(),
    child: _PinView(onCreated: onCreated),
  );
}

class _PinView extends StatefulWidget {
  const _PinView({this.onCreated});
  final VoidCallback? onCreated;
  @override
  State<_PinView> createState() => _PinViewState();
}

class _PinViewState extends State<_PinView> {
  final _pin = TextEditingController(), _confirmation = TextEditingController();
  final _pinFocus = FocusNode(), _confirmationFocus = FocusNode();
  bool _validate = false;
  @override
  void dispose() {
    _pin.dispose();
    _confirmation.dispose();
    _pinFocus.dispose();
    _confirmationFocus.dispose();
    super.dispose();
  }

  void _save() {
    if (context.read<SafetyBoxPinBloc>().state is SafetyBoxPinLoading) {
      return;
    }
    setState(() => _validate = true);
    if (_pin.text.length != 4) {
      _pinFocus.requestFocus();
      return;
    }
    if (_confirmation.text.length != 4 || _confirmation.text != _pin.text) {
      _confirmationFocus.requestFocus();
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<SafetyBoxPinBloc>().add(
      SafetyBoxPinSaveRequested(SafetyBoxPin(_pin.text)),
    );
  }

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    listener: (context, state) {
      if (state != AuthStatus.authenticated) {
        _pin.clear();
        _confirmation.clear();
        context.router.root.replaceAll([const HomeRoute()]);
      }
    },
    child: BlocConsumer<SafetyBoxPinBloc, SafetyBoxPinState>(
      listener: (context, state) {
        if (state is SafetyBoxPinFailure) {
          getIt<NavigationService>().showMessage(
            state.failure.localizedMessage(context),
          );
        } else if (state is SafetyBoxPinSuccessful) {
          _pin.clear();
          _confirmation.clear();
          if (widget.onCreated case final onCreated?) {
            onCreated();
            return;
          }
          final router = context.router.root;
          final afterReset = router.stack.any(
            (route) =>
                route.name == AccountSecurityRoute.name &&
                route.routeData.argsAs<AccountSecurityRouteArgs>().action ==
                    AccountSecurityAction.confirmPinReset,
          );
          if (afterReset) {
            router.replaceAll([
              const HomeRoute(children: [AccountRoute()]),
            ], updateExistingRoutes: false);
          } else {
            context.router.maybePop<bool>(true);
          }
        }
      },
      builder: (context, state) {
        final busy = state is SafetyBoxPinLoading;
        return AccountEditorScaffold(
          title: context.l10n.account_pin,
          description: context.l10n.pin_description,
          onBack: () => context.router.maybePop(),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AccountPinField(
                key: const ValueKey('pin-new'),
                controller: _pin,
                focusNode: _pinFocus,
                label: context.l10n.pin_new,
                enabled: !busy,
                error: _validate && _pin.text.length != 4
                    ? context.l10n.pin_length_error
                    : null,
                onChanged: (_) => setState(() {}),
                onCompleted: _confirmationFocus.requestFocus,
              ),
              SizedBox(height: 20.0.hMax),
              AccountPinField(
                key: const ValueKey('pin-confirm'),
                controller: _confirmation,
                focusNode: _confirmationFocus,
                label: context.l10n.pin_confirm,
                enabled: !busy,
                error: !_validate
                    ? null
                    : _confirmation.text.length != 4
                    ? context.l10n.pin_length_error
                    : _confirmation.text != _pin.text
                    ? context.l10n.pin_match_error
                    : null,
                onChanged: (_) => setState(() {}),
              ),
              Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  4.0.wMin,
                  20.0.hMax,
                  4.0.wMin,
                  0,
                ),
                child: Text(
                  context.l10n.pin_hint,
                  style: AccountStyles.text(
                    context,
                    AppTypography.accountPinHint,
                    color: context.colors.accountSupportingText,
                  ),
                ),
              ),
              TextButton(
                key: const ValueKey('pin-use-reset-link'),
                onPressed: busy
                    ? null
                    : () => context.router.push(
                        AccountSecurityRoute(
                          action: AccountSecurityAction.confirmPinReset,
                        ),
                      ),
                child: Text(context.l10n.security_have_reset_link),
              ),
            ],
          ),
          footer: SizedBox(
            width: double.infinity,
            child: BaseElevatedButton.primary(
              key: const ValueKey('pin-save'),
              label: context.l10n.pin_save,
              loading: busy,
              onPressed: _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.gold500,
                foregroundColor: context.colors.brown950,
                elevation: 0,
                minimumSize: Size.fromHeight(56.0.hMax),
                padding: EdgeInsets.symmetric(
                  horizontal: 20.0.wMin,
                  vertical: 16.0.hMax,
                ),
                shape: const StadiumBorder(),
                textStyle: AccountStyles.text(context, AppTypography.button),
              ),
            ),
          ),
        );
      },
    ),
  );
}
