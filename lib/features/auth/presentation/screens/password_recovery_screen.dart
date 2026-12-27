import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/presentation/widgets/fields/password_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/forms/formatters/latin_digits_input_formatter.dart';
import '../../../../injection.dart';
import '../../domain/entities/dialing_country.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/repositories/password_recovery_repository.dart';
import '../blocs/password_recovery/password_recovery_bloc.dart';
import '../ui-models/registration_password_validator.dart';
import '../widgets/auth_phone_field.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_styles.dart';

@RoutePage()
class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key, this.repository});
  final PasswordRecoveryRepository? repository;
  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  late final _recovery = widget.repository == null
      ? getIt<PasswordRecoveryBloc>()
      : PasswordRecoveryBloc(passwordRecoveryRepository: widget.repository!);
  final _email = FormControl<String>(
    validators: [Validators.required, Validators.email],
  );
  final _phone = FormControl<String>(
    validators: [Validators.required, Validators.pattern(r'^[0-9]+$')],
  );
  final _country = FormControl<DialingCountry>(value: DialingCountry.uae);
  final _code = FormControl<String>(
    validators: [Validators.required, Validators.pattern(r'^[0-9]{6}$')],
  );
  final _password = FormControl<String>(
    validators: [Validators.required, const RegistrationPasswordValidator()],
  );
  final _confirmation = FormControl<String>(validators: [Validators.required]);
  late final _identity = FormGroup({
    'email': _email,
    'phone': _phone,
    'country': _country,
  });
  late final _otp = FormGroup({'code': _code});
  late final _newPassword = FormGroup(
    {'password': _password, 'confirmation': _confirmation},
    validators: [Validators.mustMatch('password', 'confirmation')],
  );
  bool _emailMode = true;
  @override
  void initState() {
    super.initState();
    _phone.markAsDisabled();
  }

  @override
  void dispose() {
    _recovery.close();
    _identity.dispose();
    _otp.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  FormGroup _form(PasswordRecoveryStep step) => switch (step) {
    PasswordRecoveryStep.identity => _identity,
    PasswordRecoveryStep.verification => _otp,
    PasswordRecoveryStep.password => _newPassword,
  };

  void _submit({bool resend = false}) {
    final state = _recovery.state;
    if (state is PasswordRecoveryLoading) return;
    final form = _form(state.step);
    form.markAllAsTouched();
    if (!resend && !form.valid) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (resend) {
      _recovery.add(const PasswordRecoveryResendRequested());
      return;
    }
    _recovery.add(switch (state.step) {
      PasswordRecoveryStep.identity => PasswordRecoveryCodeRequested(
        destination: SignInVerificationRequired(
          username: _emailMode ? _email.value!.trim() : _phone.value!.trim(),
          areaCode: _emailMode
              ? null
              : _country.value!.callingCode.substring(1),
        ),
      ),
      PasswordRecoveryStep.verification =>
        PasswordRecoveryVerificationRequested(code: _code.value!),
      PasswordRecoveryStep.password => PasswordRecoveryChangeRequested(
        password: _password.value!,
        confirmation: _confirmation.value!,
      ),
    });
  }

  void _onState(BuildContext context, PasswordRecoveryState state) {
    if (state case PasswordRecoveryFailure(:final failure)) {
      if (state.step == PasswordRecoveryStep.password &&
          failure is ServerFailure &&
          failure.statusCode == 422) {
        for (final entry in {
          'password': _password,
          'password_confirmation': _confirmation,
        }.entries) {
          final messages = failure.fieldErrors[entry.key];
          if (messages != null && messages.isNotEmpty) {
            entry.value.setErrors({'server': messages.first});
            entry.value.markAsTouched();
          }
        }
      }
      getIt<NavigationService>().showMessage(failure.localizedMessage(context));
    } else if (state is PasswordRecoveryCodeSent && state.resent) {
      _code.reset(value: '');
      getIt<NavigationService>().showMessage(context.l10n.otp_resent_message);
    } else if (state is PasswordRecoverySuccessful) {
      getIt<NavigationService>().showMessage(context.l10n.recovery_complete);
      context.router.replaceAll([SignInRoute()]);
    }
  }

  Widget _field(
    FormControl<String> control,
    String label,
    String key, {
    bool secret = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: secret
        ? PasswordField(
            key: ValueKey(key),
            control: control,
            label: label,
            newPassword: true,
            textStyle: AuthStyles.text(context, AppTypography.input),
            decoration: AuthStyles.field(context, hint: label),
            validationMessages: {
              RegistrationPasswordValidator.validationKey: (_) =>
                  context.l10n.recovery_password_rules,
            },
          )
        : BaseReactiveTextField(
            key: ValueKey(key),
            control: control,
            label: label,
            decoration: AuthStyles.field(context, hint: label),
            textStyle: AuthStyles.text(context, AppTypography.input),
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: control == _code
                ? TextInputType.number
                : control == _email
                ? TextInputType.emailAddress
                : TextInputType.text,
            textDirection: TextDirection.ltr,
            inputFormatters: control == _code
                ? [
                    const LatinDigitsInputFormatter(),
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ]
                : null,
            autofillHints: control == _code
                ? const [AutofillHints.oneTimeCode]
                : secret
                ? const [AutofillHints.newPassword]
                : null,
            validationMessages: {
              RegistrationPasswordValidator.validationKey: (_) =>
                  context.l10n.recovery_password_rules,
            },
          ),
  );

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<PasswordRecoveryBloc, PasswordRecoveryState>(
    bloc: _recovery,
    listener: _onState,
    builder: (context, state) {
      final busy = state is PasswordRecoveryLoading;
      return PopScope(
        canPop: !busy,
        child: AuthScaffold(
          onBack: () {
            if (!busy) context.router.maybePop();
          },
          footer: const SizedBox.shrink(),
          pinFooterToBottom: false,
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: ReactiveForm(
              formGroup: _form(state.step),
              child: AbsorbPointer(
                absorbing: busy,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      state.step == PasswordRecoveryStep.identity
                          ? context.l10n.forgot_password
                          : state.step == PasswordRecoveryStep.verification
                          ? context.l10n.otp_title
                          : context.l10n.recovery_new_password,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 24),
                    if (state.step == PasswordRecoveryStep.identity) ...[
                      if (_emailMode)
                        _field(
                          _email,
                          context.l10n.email_address,
                          'recovery-email',
                        )
                      else
                        AuthPhoneField(
                          countryControl: _country,
                          phoneControl: _phone,
                          phoneFieldKey: const ValueKey('recovery-phone'),
                          maxLength: null,
                        ),
                      TextButton(
                        key: const ValueKey('recovery-mode'),
                        onPressed: busy
                            ? null
                            : () => setState(() {
                                _emailMode = !_emailMode;
                                if (_emailMode) {
                                  _phone.markAsDisabled();
                                  _email.markAsEnabled();
                                } else {
                                  _email.markAsDisabled();
                                  _phone.markAsEnabled();
                                }
                              }),
                        child: Text(
                          _emailMode
                              ? context.l10n.mobile_number
                              : context.l10n.email_address,
                        ),
                      ),
                    ],
                    if (state.step == PasswordRecoveryStep.verification) ...[
                      Text(
                        context.l10n.otp_destination_message(
                          state.destination!.destination,
                        ),
                      ),
                      _field(
                        _code,
                        context.l10n.otp_code_label,
                        'recovery-code',
                      ),
                    ],
                    if (state.step == PasswordRecoveryStep.password) ...[
                      _field(
                        _password,
                        context.l10n.recovery_new_password,
                        'recovery-password',
                        secret: true,
                      ),
                      _field(
                        _confirmation,
                        context.l10n.confirm_password,
                        'recovery-confirmation',
                        secret: true,
                      ),
                    ],
                    ReactiveFormConsumer(
                      builder: (context, form, child) =>
                          BaseElevatedButton.primary(
                            key: const ValueKey('recovery-submit'),
                            label: context.l10n.continue_action,
                            loading: busy,
                            onPressed: !busy && form.valid
                                ? () => _submit()
                                : null,
                          ),
                    ),
                    if (state.step == PasswordRecoveryStep.verification)
                      TextButton(
                        key: const ValueKey('recovery-resend'),
                        onPressed: busy ? null : () => _submit(resend: true),
                        child: Text(context.l10n.otp_resend_action),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
