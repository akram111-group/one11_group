import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/data/utils/configuration.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/password_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../../auth/presentation/ui-models/registration_password_validator.dart';
import '../../domain/entities/password_change.dart';
import '../../domain/entities/pin_reset_token.dart';
import '../../domain/entities/safety_box_pin.dart';
import '../blocs/account_security/account_security_bloc.dart';
import '../widgets/account_editor_scaffold.dart';
import '../widgets/account_pin_field.dart';
import '../widgets/account_styles.dart';
import '../widgets/personal_details_styles.dart';

enum AccountSecurityAction { password, changePin, confirmPinReset }

@RoutePage()
class AccountSecurityScreen extends StatefulWidget {
  const AccountSecurityScreen({
    required this.action,
    this.initialToken,
    super.key,
  });
  final AccountSecurityAction action;
  final PinResetToken? initialToken;
  @override
  State<AccountSecurityScreen> createState() => _AccountSecurityScreenState();
}

class _AccountSecurityScreenState extends State<AccountSecurityScreen> {
  final _bloc = getIt<AccountSecurityBloc>();
  final _current = FormControl<String>(
    validators: [
      Validators.required,
      Validators.minLength(8),
      Validators.maxLength(100),
    ],
  );
  final _password = FormControl<String>(
    validators: [Validators.required, const RegistrationPasswordValidator()],
  );
  final _confirmation = FormControl<String>(validators: [Validators.required]);
  late final _form = FormGroup(
    {
      'old_password': _current,
      'password': _password,
      'password_confirmation': _confirmation,
    },
    validators: [Validators.mustMatch('password', 'password_confirmation')],
  );
  final _oldPin = TextEditingController(),
      _newPin = TextEditingController(),
      _confirmPin = TextEditingController(),
      _link = TextEditingController();
  final _oldFocus = FocusNode(),
      _newFocus = FocusNode(),
      _confirmFocus = FocusNode();
  final _errors = <String, String>{};
  bool _resetDone = false;
  late AuthStatus _lastAuth;
  final _edits = <StreamSubscription<Object?>>[];
  @override
  void initState() {
    super.initState();
    _lastAuth = getIt<AuthBloc>().state;
    _link.text = widget.initialToken?.value ?? '';
    for (final control in _form.controls.values) {
      _edits.add(
        control.valueChanges.listen((_) {
          if (control.hasError('server')) {
            final errors = Map<String, dynamic>.from(control.errors)
              ..remove('server');
            control.setErrors(errors);
          }
        }),
      );
    }
  }

  @override
  void dispose() {
    unawaited(_bloc.close());
    for (final edit in _edits) {
      unawaited(edit.cancel());
    }
    _form.dispose();
    for (final c in [_oldPin, _newPin, _confirmPin, _link]) {
      c.clear();
      c.dispose();
    }
    for (final f in [_oldFocus, _newFocus, _confirmFocus]) {
      f.dispose();
    }
    super.dispose();
  }

  PinResetToken? get _token => PinResetToken.fromInput(
    _link.text,
    Uri.parse(getIt<Configuration>().baseUrl),
  );
  bool get _valid => switch (widget.action) {
    AccountSecurityAction.password => _form.valid,
    AccountSecurityAction.changePin =>
      _oldPin.text.length == 4 &&
          _newPin.text.length == 4 &&
          _confirmPin.text == _newPin.text,
    AccountSecurityAction.confirmPinReset => _token != null,
  };
  void _submit() {
    if (_bloc.state is AccountSecurityLoading ||
        !_valid ||
        getIt<AuthBloc>().state != AuthStatus.authenticated) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    switch (widget.action) {
      case AccountSecurityAction.password:
        _bloc.add(
          AccountSecurityPasswordChangeRequested(
            PasswordChange(
              current: _current.value!,
              password: _password.value!,
              confirmation: _confirmation.value!,
            ),
          ),
        );
      case AccountSecurityAction.changePin:
        _bloc.add(
          AccountSecurityPinChangeRequested(
            SafetyBoxPin(_oldPin.text),
            SafetyBoxPin(_newPin.text),
          ),
        );
      case AccountSecurityAction.confirmPinReset:
        _bloc.add(AccountSecurityResetConfirmed(_token!));
    }
  }

  void _signIn() {
    final router = context.router;
    router.push(
      SignInRoute(
        onAuthenticated: () =>
            router.popUntilRouteWithName(AccountSecurityRoute.name),
      ),
    );
  }

  void _result(AccountSecurityState state) {
    if (state is AccountSecurityFailure) {
      final failure = state.failure;
      if (failure is ServerFailure) {
        for (final entry in _form.controls.entries) {
          final message = failure.fieldErrors[entry.key]?.firstOrNull;
          if (message != null) entry.value.setErrors({'server': message});
        }
        if (failure.statusCode == 400 &&
            widget.action == AccountSecurityAction.password) {
          _current.setErrors({'server': failure.localizedMessage(context)});
        }
        setState(() {
          for (final entry in failure.fieldErrors.entries) {
            if (entry.value.isNotEmpty) _errors[entry.key] = entry.value.first;
          }
          if (failure.statusCode == 400 &&
              widget.action == AccountSecurityAction.changePin) {
            _errors['old_pin'] = failure.localizedMessage(context);
          }
        });
      }
      getIt<NavigationService>().showMessage(failure.localizedMessage(context));
    } else if (state is AccountSecuritySuccessful) {
      if (widget.action == AccountSecurityAction.password) {
        TextInput.finishAutofillContext();
      }
      _form.reset();
      _oldPin.clear();
      _newPin.clear();
      _confirmPin.clear();
      _link.clear();
      if (widget.action == AccountSecurityAction.confirmPinReset) {
        setState(() => _resetDone = true);
      } else {
        getIt<NavigationService>().showMessage(
          widget.action == AccountSecurityAction.password
              ? context.l10n.security_password_saved
              : context.l10n.security_pin_saved,
        );
        context.router.maybePop<bool>(true);
      }
    }
  }

  Widget _passwordField(
    FormControl<String> control,
    String label,
    String key, {
    bool fresh = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
          child: Text(
            label,
            style: AccountStyles.text(
              context,
              AppTypography.accountSection,
              color: context.colors.accountSupportingText,
            ),
          ),
        ),
        PasswordField(
          key: ValueKey(key),
          control: control,
          showErrors: control == _confirmation
              ? (field) =>
                    field.invalid &&
                    field.touched &&
                    (field.value?.isNotEmpty == true ||
                        field.hasError('server'))
              : null,
          label: label,
          newPassword: fresh,
          textStyle: AccountStyles.text(context, AppTypography.input),
          visibilityIcon: PersonalDetailsStyles.icon(
            context,
            Assets.icons.svg.accountDetails.eye,
            size: 21,
          ),
          decoration: PersonalDetailsStyles.field(
            context,
            hint: label,
            icon: Assets.icons.svg.accountDetails.lock,
          ),
          validationMessages: {
            ValidationMessage.mustMatch: (_) =>
                context.l10n.passwords_do_not_match,
            RegistrationPasswordValidator.validationKey: (_) =>
                context.l10n.recovery_password_rules,
          },
        ),
      ],
    ),
  );
  Widget _pinField(
    TextEditingController controller,
    FocusNode focus,
    String label,
    String key, {
    VoidCallback? next,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: AccountPinField(
      key: ValueKey(key),
      controller: controller,
      focusNode: focus,
      label: label,
      error: _errors[key],
      onCompleted: next,
      onChanged: (_) => setState(() => _errors.remove(key)),
    ),
  );
  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthStatus>(
    bloc: getIt<AuthBloc>(),
    listener: (context, status) {
      if (_lastAuth == AuthStatus.authenticated &&
          status != AuthStatus.authenticated) {
        _form.reset();
        _oldPin.clear();
        _newPin.clear();
        _confirmPin.clear();
        _link.clear();
        context.router.root.replaceAll([SignInRoute()]);
      }
      setState(() => _lastAuth = status);
    },
    child: BlocConsumer<AccountSecurityBloc, AccountSecurityState>(
      bloc: _bloc,
      listener: (_, state) => _result(state),
      builder: (context, state) {
        final busy = state is AccountSecurityLoading;
        final signedIn = getIt<AuthBloc>().state == AuthStatus.authenticated;
        final title = switch (widget.action) {
          AccountSecurityAction.password =>
            context.l10n.security_change_password,
          AccountSecurityAction.changePin => context.l10n.security_change_pin,
          AccountSecurityAction.confirmPinReset =>
            context.l10n.security_reset_pin,
        };
        return PopScope(
          canPop: !busy,
          child: ReactiveForm(
            formGroup: _form,
            child: ReactiveFormConsumer(
              builder: (context, form, child) => AccountEditorScaffold(
                title: title,
                description: widget.action == AccountSecurityAction.password
                    ? context.l10n.security_password_description
                    : widget.action == AccountSecurityAction.changePin
                    ? context.l10n.security_pin_description
                    : context.l10n.security_reset_description,
                onBack: () {
                  if (!busy) context.router.maybePop();
                },
                body: AbsorbPointer(
                  absorbing: busy,
                  child: !signedIn
                      ? Text(context.l10n.security_sign_in_required)
                      : _resetDone
                      ? Text(context.l10n.security_reset_complete)
                      : switch (widget.action) {
                          AccountSecurityAction.password => Column(
                            children: [
                              _passwordField(
                                _current,
                                context.l10n.security_current_password,
                                'security-old-password',
                              ),
                              _passwordField(
                                _password,
                                context.l10n.password,
                                'security-new-password',
                                fresh: true,
                              ),
                              _passwordField(
                                _confirmation,
                                context.l10n.confirm_password,
                                'security-confirm-password',
                                fresh: true,
                              ),
                              Text(
                                context.l10n.recovery_password_rules,
                                style: AccountStyles.text(
                                  context,
                                  AppTypography.accountPinHint,
                                  color: context.colors.accountSupportingText,
                                ),
                              ),
                            ],
                          ),
                          AccountSecurityAction.changePin => Column(
                            children: [
                              _pinField(
                                _oldPin,
                                _oldFocus,
                                context.l10n.security_current_pin,
                                'old_pin',
                                next: _newFocus.requestFocus,
                              ),
                              _pinField(
                                _newPin,
                                _newFocus,
                                context.l10n.pin_new,
                                'new_pin',
                                next: _confirmFocus.requestFocus,
                              ),
                              _pinField(
                                _confirmPin,
                                _confirmFocus,
                                context.l10n.pin_confirm,
                                'confirm_pin',
                              ),
                              if (_confirmPin.text.isNotEmpty &&
                                  _newPin.text != _confirmPin.text)
                                Text(context.l10n.pin_match_error),
                              TextButton(
                                key: const ValueKey('security-use-reset-link'),
                                onPressed: () => context.router.push(
                                  AccountSecurityRoute(
                                    action:
                                        AccountSecurityAction.confirmPinReset,
                                  ),
                                ),
                                child: Text(
                                  context.l10n.security_have_reset_link,
                                ),
                              ),
                            ],
                          ),
                          AccountSecurityAction.confirmPinReset => TextField(
                            key: const ValueKey('security-reset-link'),
                            controller: _link,
                            obscureText: true,
                            autocorrect: false,
                            enableSuggestions: false,
                            textDirection: TextDirection.ltr,
                            decoration: PersonalDetailsStyles.field(
                              context,
                              hint: context.l10n.security_reset_link,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        },
                ),
                footer: SizedBox(
                  width: double.infinity,
                  child: BaseElevatedButton.primary(
                    key: const ValueKey('security-submit'),
                    label: !signedIn
                        ? context.l10n.sign_in_title
                        : _resetDone
                        ? context.l10n.security_create_pin
                        : widget.action == AccountSecurityAction.confirmPinReset
                        ? context.l10n.security_reset_confirm
                        : widget.action == AccountSecurityAction.password
                        ? context.l10n.security_update
                        : context.l10n.details_save,
                    loading: busy,
                    onPressed: busy
                        ? null
                        : !signedIn
                        ? _signIn
                        : _resetDone
                        ? () => context.router.push(const SafetyBoxPinRoute())
                        : _valid
                        ? _submit
                        : null,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
