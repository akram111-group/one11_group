import 'package:auto_route/auto_route.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/presentation/widgets/fields/password_field.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/forms/formatters/latin_digits_input_formatter.dart';
import '../../../../injection.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../data/repositories/password_recovery_repository_impl.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/entities/dialing_country.dart';
import '../../domain/repositories/password_recovery_repository.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_styles.dart';
import '../widgets/auth_phone_field.dart';
import '../ui-models/registration_password_validator.dart';

@RoutePage()
class PasswordRecoveryScreen extends StatefulWidget {
  const PasswordRecoveryScreen({super.key, this.repository});
  final PasswordRecoveryRepository? repository;
  @override
  State<PasswordRecoveryScreen> createState() => _PasswordRecoveryScreenState();
}

class _PasswordRecoveryScreenState extends State<PasswordRecoveryScreen> {
  late final _repository =
      widget.repository ??
      PasswordRecoveryRepositoryImpl(
        Dio(
          BaseOptions(
            baseUrl: getIt<Dio>().options.baseUrl,
            connectTimeout: const Duration(seconds: 20),
            receiveTimeout: const Duration(seconds: 30),
            sendTimeout: const Duration(seconds: 30),
          ),
        ),
      );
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
  int _step = 0;
  bool _busy = false, _emailMode = true;
  SignInVerificationRequired? _destination;
  @override
  void initState() {
    super.initState();
    _phone.markAsDisabled();
  }

  @override
  void dispose() {
    _repository.dispose();
    _identity.dispose();
    _otp.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  FormGroup get _form => [_identity, _otp, _newPassword][_step];

  Future<void> _submit({bool resend = false}) async {
    if (_busy) return;
    _form.markAllAsTouched();
    if (!resend && !_form.valid) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _busy = true);
    final destination = SignInVerificationRequired(
      username: _emailMode ? _email.value!.trim() : _phone.value!.trim(),
      areaCode: _emailMode ? null : _country.value!.callingCode.substring(1),
    );
    final result = resend
        ? await _repository.resend()
        : switch (_step) {
            0 => await _repository.requestCode(destination),
            1 => await _repository.verify(_code.value!),
            _ => await _repository.changePassword(
              _password.value!,
              _confirmation.value!,
            ),
          };
    if (!mounted) return;
    setState(() => _busy = false);
    result.fold(
      (failure) {
        if (_step == 2 &&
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
        getIt<NavigationService>().showMessage(
          failure.localizedMessage(context),
        );
      },
      (_) {
        if (resend) {
          _code.reset(value: '');
          getIt<NavigationService>().showMessage(
            context.l10n.otp_resent_message,
          );
        } else if (_step == 2) {
          getIt<NavigationService>().showMessage(
            context.l10n.recovery_complete,
          );
          context.router.replaceAll([SignInRoute()]);
        } else {
          setState(() {
            _destination ??= destination;
            _step++;
          });
        }
      },
    );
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
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AuthScaffold(
      onBack: () {
        if (!_busy) context.router.maybePop();
      },
      footer: const SizedBox.shrink(),
      pinFooterToBottom: false,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: ReactiveForm(
          formGroup: _form,
          child: AbsorbPointer(
            absorbing: _busy,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _step == 0
                      ? context.l10n.forgot_password
                      : _step == 1
                      ? context.l10n.otp_title
                      : context.l10n.recovery_new_password,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 24),
                if (_step == 0) ...[
                  if (_emailMode)
                    _field(_email, context.l10n.email_address, 'recovery-email')
                  else
                    AuthPhoneField(
                      countryControl: _country,
                      phoneControl: _phone,
                      phoneFieldKey: const ValueKey('recovery-phone'),
                      maxLength: null,
                    ),
                  TextButton(
                    key: const ValueKey('recovery-mode'),
                    onPressed: _busy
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
                if (_step == 1) ...[
                  Text(
                    context.l10n.otp_destination_message(
                      _destination!.destination,
                    ),
                  ),
                  _field(_code, context.l10n.otp_code_label, 'recovery-code'),
                ],
                if (_step == 2) ...[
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
                  builder: (context, form, child) => BaseElevatedButton.primary(
                    key: const ValueKey('recovery-submit'),
                    label: context.l10n.continue_action,
                    loading: _busy,
                    onPressed: !_busy && form.valid ? () => _submit() : null,
                  ),
                ),
                if (_step == 1)
                  TextButton(
                    key: const ValueKey('recovery-resend'),
                    onPressed: _busy ? null : () => _submit(resend: true),
                    child: Text(context.l10n.otp_resend_action),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
