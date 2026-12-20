import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/sign_in_result.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/sign_in_credentials.dart';
import '../auth_destination.dart';
import '../blocs/sign_in_cubit.dart';
import '../ui-models/sign_in_input.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/sign_in_form.dart';
import '../widgets/sign_in_legal_footer.dart';

@RoutePage()
class SignInScreen extends StatelessWidget {
  const SignInScreen({this.onNavigate, this.onAuthenticated, super.key});

  final ValueChanged<AuthDestination>? onNavigate;
  final VoidCallback? onAuthenticated;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<SignInCubit>(),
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

  void _navigate(AuthDestination destination) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (widget.onNavigate case final callback?) {
      callback(destination);
    } else if (destination == AuthDestination.createAccount) {
      context.router.push(CreateAccountRoute());
    } else if (destination == AuthDestination.forgotPassword) {
      context.router.push(PasswordRecoveryRoute());
    } else {
      getIt<NavigationService>().showMessage(
        context.l10n.page_unavailable_message,
      );
    }
  }

  void _toggleMode(SignInInputForm form) {
    context.read<SignInCubit>().reset();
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
    if (context.read<SignInCubit>().state.status == RequestStatus.loading) {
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
    context.read<SignInCubit>().signIn(credentials);
  }

  @override
  Widget build(BuildContext context) => SignInInputFormBuilder(
    model: const SignInInput(),
    initState: (_, form) => form.emailControl.markAsDisabled(),
    builder: (context, form, child) =>
        BlocConsumer<SignInCubit, RequestState<SignInResult>>(
          listener: (context, state) {
            if (state.status == RequestStatus.failure) {
              if (state.failure case ServerFailure(:final fieldErrors)) {
                final controls = <String, AbstractControl<dynamic>>{
                  'username': _emailMode
                      ? form.emailControl
                      : form.phoneControl,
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
                state.failure!.localizedMessage(context),
              );
            } else if (state.status == RequestStatus.success) {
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
          builder: (context, state) => AuthScaffold(
            onBack: () {
              if (context.router.canPop()) {
                context.router.maybePop();
              } else {
                context.router.replace(const WelcomeRoute());
              }
            },
            body: SignInForm(
              form: form,
              emailMode: _emailMode,
              loading: state.status == RequestStatus.loading,
              onSubmit: () => _submit(form),
              onCreateAccount: () => _navigate(AuthDestination.createAccount),
              onForgotPassword: () => _navigate(AuthDestination.forgotPassword),
              onUaePass: () {
                FocusManager.instance.primaryFocus?.unfocus();
                context.read<SignInCubit>().signInWithUaePass();
              },
              onToggleMode: () => _toggleMode(form),
            ),
            footer: SignInLegalFooter(
              onTerms: () => _navigate(AuthDestination.terms),
              onPrivacy: () => _navigate(AuthDestination.privacy),
            ),
          ),
        ),
  );
}
