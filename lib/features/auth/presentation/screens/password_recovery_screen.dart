import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/presentation/widgets/fields/password_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/dialing_country.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/repositories/password_recovery_repository.dart';
import '../blocs/password_recovery/password_recovery_bloc.dart';
import '../ui-models/registration_password_validator.dart';
import '../widgets/auth_code_field.dart';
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
  bool _emailMode = false;
  @override
  void initState() {
    super.initState();
    _email.markAsDisabled();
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
    if (!resend) {
      final form = _form(state.step);
      form.markAllAsTouched();
      if (!form.valid) return;
    }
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
    } else if (state is PasswordRecoveryCodeSent) {
      _newPassword.reset();
      _code.reset(value: '');
    } else if (state is PasswordRecoveryInitial ||
        state is PasswordRecoveryVerified) {
      _code.reset(value: '');
    } else if (state is PasswordRecoverySuccessful) {
      getIt<NavigationService>().showMessage(context.l10n.recovery_complete);
      _signIn();
    }
  }

  void _signIn() {
    FocusManager.instance.primaryFocus?.unfocus();
    final router = context.router;
    if (router.stack.any((entry) => entry.name == SignInRoute.name)) {
      router.popUntilRouteWithName(SignInRoute.name);
    } else {
      router.replace(SignInRoute());
    }
  }

  void _back() {
    if (_recovery.state is PasswordRecoveryLoading) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_recovery.state.step == PasswordRecoveryStep.identity) {
      _signIn();
    } else {
      _recovery.add(const PasswordRecoveryBackRequested());
    }
  }

  void _toggleMode() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      (_emailMode ? _email : _phone).markAsDisabled();
      _emailMode = !_emailMode;
      (_emailMode ? _email : _phone).markAsEnabled();
    });
  }

  Color get _hintColor => context.theme.brightness == Brightness.light
      ? context.colors.gray500
      : context.colors.muted;

  Widget _identityFields() {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_emailMode)
          BaseReactiveTextField(
            key: const ValueKey('recovery-email'),
            control: _email,
            label: l.email_address,
            decoration: AuthStyles.field(
              context,
              hint: l.recovery_email_hint,
              hintColor: _hintColor,
              icon: Assets.icons.svg.auth.recoveryEmail,
            ),
            textStyle: AuthStyles.text(context, AppTypography.input),
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onSubmitted: _submit,
            textDirection: TextDirection.ltr,
            autofillHints: const [AutofillHints.email],
          )
        else
          AuthPhoneField(
            countryControl: _country,
            phoneControl: _phone,
            phoneFieldKey: const ValueKey('recovery-phone'),
            hintColor: _hintColor,
            maxLength: null,
          ),
        SizedBox(height: 2.0.hMax),
        Center(
          child: TextButton(
            key: const ValueKey('recovery-mode'),
            onPressed: _toggleMode,
            style: TextButton.styleFrom(
              foregroundColor: context.colors.secondaryText,
              textStyle: AuthStyles.text(context, AppTypography.tab),
            ),
            child: Text(
              _emailMode ? l.recovery_with_mobile : l.recovery_with_email,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        SizedBox(height: 18.0.hMax),
      ],
    );
  }

  Widget _verificationFields() {
    final l = context.l10n;
    return Column(
      children: [
        AuthCodeField(
          key: const ValueKey('recovery-code'),
          control: _code,
          onSubmitted: _submit,
        ),
        SizedBox(height: 8.0.hMax),
        TextButton(
          key: const ValueKey('recovery-resend'),
          onPressed: () => _submit(resend: true),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '${l.recovery_missing_code} ',
                  style: AuthStyles.text(
                    context,
                    AppTypography.tab,
                    color: context.colors.secondaryText,
                  ).copyWith(fontWeight: FontWeight.w300),
                ),
                TextSpan(
                  text: l.recovery_resend,
                  style: AuthStyles.text(context, AppTypography.tab),
                ),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ),
        SizedBox(height: 18.0.hMax),
      ],
    );
  }

  Widget _passwordField({required bool confirm}) {
    final label = confirm
        ? context.l10n.recovery_repeat_password
        : context.l10n.recovery_enter_password;
    final assets = Assets.icons.svg.auth;
    return PasswordField(
      key: ValueKey(confirm ? 'recovery-confirmation' : 'recovery-password'),
      control: confirm ? _confirmation : _password,
      label: label,
      newPassword: true,
      textStyle: AuthStyles.text(context, AppTypography.input),
      decoration: AuthStyles.field(
        context,
        hint: label,
        hintColor: _hintColor,
        icon: assets.lock,
      ),
      visibilityIcon: AuthAssetIcon(asset: assets.eye, size: 21),
      textInputAction: confirm ? TextInputAction.done : TextInputAction.next,
      onSubmitted: confirm ? _submit : null,
      validationMessages: {
        RegistrationPasswordValidator.validationKey: (_) =>
            context.l10n.recovery_password_rules,
      },
    );
  }

  Widget _instructions(PasswordRecoveryState state) {
    final l = context.l10n;
    final style = AuthStyles.text(
      context,
      AppTypography.authIntro,
      color: context.colors.secondaryText,
    );
    if (state.step != PasswordRecoveryStep.verification) {
      return Text(
        state.step == PasswordRecoveryStep.identity
            ? l.recovery_intro
            : l.recovery_password_intro,
        style: style,
      );
    }
    final destination = state.destination!;
    final number = destination.username;
    final display = destination.areaCode == '971' && number.length == 9
        ? '+971 ${number.substring(0, 2)} ${number.substring(2, 5)} ${number.substring(5)}'
        : destination.destination;
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          TextSpan(
            text: destination.isEmail
                ? l.recovery_check_email
                : l.recovery_check_phone,
          ),
          TextSpan(
            text: ' \u2066$display\u2069 ',
            style: TextStyle(
              color: context.colors.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
          TextSpan(text: l.recovery_code_instruction),
        ],
      ),
    );
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocConsumer<PasswordRecoveryBloc, PasswordRecoveryState>(
    bloc: _recovery,
    listener: _onState,
    builder: (context, state) {
      final l = context.l10n;
      final busy = state is PasswordRecoveryLoading;
      final step = state.step;
      return PopScope(
        canPop: !busy && step == PasswordRecoveryStep.identity,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !busy && step != PasswordRecoveryStep.identity) {
            _back();
          }
        },
        child: AuthScaffold(
          onBack: _back,
          footer: Padding(
            padding: EdgeInsets.only(
              top: 24.0.hMax,
              bottom: (24.0.hMax - MediaQuery.paddingOf(context).bottom).clamp(
                0.0,
                24.0.hMax,
              ),
            ),
            child: TextButton(
              key: const ValueKey('recovery-sign-in'),
              onPressed: busy ? null : _signIn,
              style: TextButton.styleFrom(
                foregroundColor: context.colors.onSurface,
                textStyle: AuthStyles.text(
                  context,
                  AppTypography.tab,
                ).copyWith(fontWeight: FontWeight.w500),
              ),
              child: Text(l.recovery_sign_in),
            ),
          ),
          body: Padding(
            padding: EdgeInsets.fromLTRB(
              context.dimens.pageInset.wMin,
              40.0.hMax,
              context.dimens.pageInset.wMin,
              0,
            ),
            child: ReactiveForm(
              key: ValueKey(step),
              formGroup: _form(step),
              child: AbsorbPointer(
                absorbing: busy,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      step == PasswordRecoveryStep.verification
                          ? l.recovery_verify_title
                          : l.recovery_title,
                      style: AuthStyles.text(context, AppTypography.pageTitle),
                    ),
                    SizedBox(height: 8.0.hMax),
                    _instructions(state),
                    SizedBox(height: 28.0.hMax),
                    if (step == PasswordRecoveryStep.identity)
                      _identityFields()
                    else if (step == PasswordRecoveryStep.verification)
                      _verificationFields()
                    else ...[
                      _passwordField(confirm: false),
                      SizedBox(height: 12.0.hMax),
                      _passwordField(confirm: true),
                      SizedBox(height: 16.0.hMax),
                      Text(
                        l.recovery_password_rules,
                        style: AuthStyles.text(
                          context,
                          AppTypography.caption,
                          color: context.colors.secondaryText,
                        ),
                      ),
                      SizedBox(height: 32.0.hMax),
                    ],
                    if (state is PasswordRecoveryFailure ||
                        (state is PasswordRecoveryCodeSent && state.resent))
                      Padding(
                        padding: EdgeInsets.only(bottom: 16.0.hMax),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            state is PasswordRecoveryFailure
                                ? state.failure.localizedMessage(context)
                                : l.otp_resent_message,
                            textAlign: TextAlign.center,
                            style: AuthStyles.text(
                              context,
                              AppTypography.tab,
                              color: state is PasswordRecoveryFailure
                                  ? context.colors.error
                                  : context.colors.secondaryText,
                            ),
                          ),
                        ),
                      ),
                    ReactiveFormConsumer(
                      builder: (context, form, child) =>
                          BaseElevatedButton.primary(
                            key: const ValueKey('recovery-submit'),
                            label: switch (step) {
                              PasswordRecoveryStep.identity => l.recovery_send,
                              PasswordRecoveryStep.verification =>
                                l.recovery_verify,
                              PasswordRecoveryStep.password => l.recovery_reset,
                            },
                            loading: busy,
                            style: ElevatedButton.styleFrom(
                              minimumSize: Size.fromHeight(56.0.hMax),
                              disabledBackgroundColor: context.colors.primary,
                              disabledForegroundColor: Theme.of(
                                context,
                              ).colorScheme.onPrimary,
                              textStyle: AuthStyles.text(
                                context,
                                AppTypography.button,
                              ),
                            ),
                            onPressed: !busy && form.valid ? _submit : null,
                          ),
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
