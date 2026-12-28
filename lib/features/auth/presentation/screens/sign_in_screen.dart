import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:local_auth/local_auth.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../data/services/biometric_login_service.dart';
import '../../domain/entities/sign_in_credentials.dart';
import '../../domain/entities/sign_in_result.dart';
import '../auth_destination.dart';
import '../blocs/biometric_access/biometric_access_bloc.dart';
import '../blocs/sign_in/sign_in_bloc.dart';
import '../ui-models/sign_in_input.dart';
import '../widgets/auth_legal_text.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/biometric_login_feedback.dart';
import '../widgets/sign_in_form.dart';
import '../widgets/sign_in_legal_footer.dart';

@RoutePage()
class SignInScreen extends StatelessWidget {
  const SignInScreen({this.onNavigate, this.onAuthenticated, super.key});

  final ValueChanged<AuthDestination>? onNavigate;
  final VoidCallback? onAuthenticated;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<SignInBloc>(),
    child: _SignInView(
      onNavigate: onNavigate,
      onAuthenticated: onAuthenticated,
    ),
  );
}

class _SignInView extends StatefulWidget {
  const _SignInView({this.onNavigate, this.onAuthenticated});

  final ValueChanged<AuthDestination>? onNavigate;
  final VoidCallback? onAuthenticated;

  @override
  State<_SignInView> createState() => _SignInViewState();
}

class _SignInViewState extends State<_SignInView> {
  bool _emailMode = false;
  final _biometrics = getIt<BiometricAccessBloc>();
  bool _canUseBiometrics = false, _biometricBusy = false;
  List<BiometricType> _biometricTypes = [];
  @override
  void initState() {
    super.initState();
    _loadBiometrics();
  }

  Future<void> _loadBiometrics() async {
    final completed = _biometrics.stream
        .where((state) => state is BiometricAccessReady)
        .take(1)
        .drain<void>();
    _biometrics.add(const BiometricAccessRequested(forSignIn: true));
    await completed;
    if (!mounted) return;
    if (_biometrics.state case BiometricAccessReady(
      :final enabled,
      :final types,
    )) {
      setState(() {
        _canUseBiometrics = enabled;
        _biometricTypes = types;
      });
    }
  }

  Future<void> _signInWithBiometrics() async {
    if (_biometricBusy || context.read<SignInBloc>().state is SignInLoading) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<SignInBloc>().add(SignInReset());
    setState(() => _biometricBusy = true);
    final completed = _biometrics.stream
        .where((state) => state is BiometricAccessCompleted)
        .take(1)
        .drain<void>();
    _biometrics.add(
      BiometricLoginRequested(reason: context.l10n.biometric_sign_in_reason),
    );
    await completed;
    if (!mounted) return;
    setState(() => _biometricBusy = false);
    final outcome = _biometrics.state;
    if (outcome is! BiometricAccessCompleted) return;
    final result = outcome.result;
    if (result == BiometricLoginResult.success &&
        getIt<AuthBloc>().state == AuthStatus.authenticated) {
      if (widget.onAuthenticated case final callback?) {
        callback();
      } else {
        context.router.replaceAll([const HomeRoute()]);
      }
    } else {
      final error = biometricLoginError(context, result);
      if (error != null) getIt<NavigationService>().showMessage(error);
      await _loadBiometrics();
    }
  }

  @override
  void dispose() {
    _biometrics.close();
    super.dispose();
  }

  void _navigate(AuthDestination destination) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (widget.onNavigate case final callback?) {
      callback(destination);
    } else if (destination == AuthDestination.createAccount) {
      context.router.push(CreateAccountRoute());
    } else if (destination == AuthDestination.forgotPassword) {
      context.router.push(PasswordRecoveryRoute());
    } else if (destination == AuthDestination.privacy) {
      openAuthPrivacyPolicy(context);
    } else {
      getIt<NavigationService>().showMessage(
        context.l10n.page_unavailable_message,
      );
    }
  }

  void _toggleMode(SignInInputForm form) {
    context.read<SignInBloc>().add(SignInReset());
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _emailMode = !_emailMode);
    if (_emailMode) {
      form.phoneControl.markAsDisabled();
      form.countryControl.markAsDisabled();
      form.emailControl.markAsEnabled();
    } else {
      form.emailControl.markAsDisabled();
      form.countryControl.markAsEnabled();
      form.phoneControl.markAsEnabled();
    }
  }

  void _submit(SignInInputForm form) {
    if (context.read<SignInBloc>().state is SignInLoading) {
      return;
    }
    if (_emailMode) {
      form.emailControl.updateValue(form.emailControl.value?.trim());
    }
    form.form.markAllAsTouched();
    if (!form.form.valid) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final password = form.passwordControl.value!;
    final credentials = _emailMode
        ? EmailSignInCredentials(
            email: form.emailControl.value!,
            password: password,
          )
        : PhoneSignInCredentials(
            callingCode: form.countryControl.value!.callingCode,
            nationalNumber: form.phoneControl.value!,
            password: password,
          );
    context.read<SignInBloc>().add(SignInRequested(credentials));
  }

  @override
  Widget build(BuildContext context) => SignInInputFormBuilder(
    model: const SignInInput(),
    initState: (_, form) => form.emailControl.markAsDisabled(),
    builder: (context, form, child) => BlocConsumer<SignInBloc, SignInState>(
      listener: (context, state) {
        if (state is SignInFailure) {
          if (state.failure case ServerFailure(:final fieldErrors)) {
            final controls = <String, AbstractControl<dynamic>>{
              'username': _emailMode ? form.emailControl : form.phoneControl,
              'areaCode': form.countryControl,
              'password': form.passwordControl,
            };
            for (final entry in fieldErrors.entries) {
              final control = controls[entry.key];
              if (control != null &&
                  !control.disabled &&
                  entry.value.isNotEmpty) {
                control.setErrors({
                  ...control.errors,
                  'server': entry.value.first,
                }, markAsDirty: false);
                control.markAsTouched();
              }
            }
          }
          getIt<NavigationService>().showMessage(
            state.failure.localizedMessage(context),
          );
        } else if (state is SignInSuccessful) {
          switch (state.data!) {
            case final SignInVerificationRequired challenge:
              FocusManager.instance.primaryFocus?.unfocus();
              context.router.push(
                VerificationRoute(
                  challenge: challenge,
                  onAuthenticated: widget.onAuthenticated,
                ),
              );
            case SignInAuthenticated():
              TextInput.finishAutofillContext();
              if (widget.onAuthenticated case final callback?) {
                callback();
              } else {
                context.router.replaceAll([const HomeRoute()]);
              }
          }
        }
      },
      builder: (context, state) => PopScope(
        canPop: !_biometricBusy,
        child: AuthScaffold(
          onBack: () {
            if (_biometricBusy) return;
            if (context.router.canPop()) {
              context.router.maybePop();
            } else {
              context.router.replace(const WelcomeRoute());
            }
          },
          body: SignInForm(
            form: form,
            emailMode: _emailMode,
            loading: state is SignInLoading || _biometricBusy,
            biometricLabel: _canUseBiometrics
                ? biometricLoginLabel(context, _biometricTypes)
                : null,
            biometricIcon: _biometricTypes.contains(BiometricType.face)
                ? Icons.face_outlined
                : Icons.fingerprint,
            onBiometric: _signInWithBiometrics,
            onSubmit: () => _submit(form),
            onCreateAccount: () => _navigate(AuthDestination.createAccount),
            onForgotPassword: () => _navigate(AuthDestination.forgotPassword),
            onUaePass: () {
              FocusManager.instance.primaryFocus?.unfocus();
              context.read<SignInBloc>().add(SignInWithUaePassRequested());
            },
            onToggleMode: () => _toggleMode(form),
          ),
          footer: SignInLegalFooter(
            onTerms: () => _navigate(AuthDestination.terms),
            onPrivacy: () => _navigate(AuthDestination.privacy),
          ),
        ),
      ),
    ),
  );
}
