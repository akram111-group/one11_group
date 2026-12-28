import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/registration_details.dart';
import '../../domain/entities/registration_result.dart';
import '../auth_destination.dart';
import '../blocs/create_account/create_account_bloc.dart';
import '../ui-models/create_account_input.dart';
import '../widgets/auth_legal_text.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_styles.dart';
import '../widgets/create_account_form.dart';
import '../widgets/registration_cooldown.dart';

@RoutePage()
class CreateAccountScreen extends StatelessWidget {
  const CreateAccountScreen({
    this.onNavigate,
    this.onVerificationRequired,
    this.onAuthenticated,
    super.key,
  });
  final ValueChanged<AuthDestination>? onNavigate;
  final ValueChanged<RegistrationVerificationRequired>? onVerificationRequired;
  final VoidCallback? onAuthenticated;

  void _navigate(BuildContext context, AuthDestination destination) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (onNavigate case final callback?) {
      callback(destination);
    } else if (destination == AuthDestination.uaePassSignUp) {
      context.router.push(UaePassSignUpRoute());
    } else if (destination == AuthDestination.signIn) {
      if (context.router.stack.any((entry) => entry.name == SignInRoute.name)) {
        context.router.popUntilRouteWithName(SignInRoute.name);
      } else {
        context.router.replace(SignInRoute());
      }
    } else if (destination == AuthDestination.privacy) {
      openAuthPrivacyPolicy(context);
    } else {
      getIt<NavigationService>().showMessage(
        context.l10n.page_unavailable_message,
      );
    }
  }

  void _submit(BuildContext context, CreateAccountInputForm form) {
    if (context.read<CreateAccountBloc>().state is CreateAccountLoading) {
      return;
    }
    form.firstNameControl.updateValue(form.firstNameControl.value?.trim());
    form.lastNameControl.updateValue(form.lastNameControl.value?.trim());
    form.emailControl.updateValue(form.emailControl.value?.trim());
    form.form.markAllAsTouched();
    if (!form.form.valid) return;
    FocusManager.instance.primaryFocus?.unfocus();
    context.read<CreateAccountBloc>().add(
      CreateAccountRequested(
        RegistrationDetails(
          firstName: form.firstNameControl.value!,
          lastName: form.lastNameControl.value!,
          dateOfBirth: form.dateOfBirthControl.value!,
          callingCode: form.countryControl.value!.callingCode,
          nationalNumber: form.phoneControl.value!,
          email: form.emailControl.value!,
          password: form.passwordControl.value!,
          passwordConfirmation: form.confirmPasswordControl.value!,
          acceptedTerms: form.acceptedTermsControl.value!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<CreateAccountBloc>(),
    child: CreateAccountInputFormBuilder(
      model: const CreateAccountInput(),
      builder: (context, form, child) =>
          BlocConsumer<CreateAccountBloc, CreateAccountState>(
            listener: (context, state) {
              if (state is CreateAccountFailure) {
                if (state.failure case ServerFailure(:final fieldErrors)) {
                  final controls = <String, AbstractControl<dynamic>>{
                    'name': form.firstNameControl,
                    'lastName': form.lastNameControl,
                    'email': form.emailControl,
                    'areaCode': form.countryControl,
                    'mobile': form.phoneControl,
                    'dob': form.dateOfBirthControl,
                    'password': form.passwordControl,
                    'password_confirmation': form.confirmPasswordControl,
                  };
                  for (final entry in fieldErrors.entries) {
                    final control = controls[entry.key];
                    if (control != null && entry.value.isNotEmpty) {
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
              } else if (state is CreateAccountSuccessful) {
                switch (state.data!) {
                  case RegistrationCreated():
                    TextInput.finishAutofillContext();
                    _navigate(context, AuthDestination.signIn);
                    getIt<NavigationService>().showMessage(
                      context.l10n.registration_created_message,
                    );
                  case final RegistrationVerificationRequired challenge:
                    if (onVerificationRequired case final callback?) {
                      callback(challenge);
                    } else {
                      getIt<NavigationService>().showMessage(
                        context.l10n.verification_code_sent_message,
                      );
                    }
                  case RegistrationAuthenticated():
                    TextInput.finishAutofillContext();
                    if (onAuthenticated case final callback?) {
                      callback();
                    } else {
                      context.router.replace(const HomeRoute());
                    }
                }
              }
            },
            builder: (context, state) => AuthScaffold(
              onBack: () {
                if (context.router.canPop()) {
                  context.router.maybePop();
                } else {
                  _navigate(context, AuthDestination.signIn);
                }
              },
              pinFooterToBottom: false,
              body: RegistrationCooldown(
                until: context.read<CreateAccountBloc>().retryAt,
                builder: (context, seconds) => CreateAccountForm(
                  retrySeconds: seconds,
                  form: form,
                  loading: state is CreateAccountLoading,
                  onSubmit: () => _submit(context, form),
                  onSignIn: () => _navigate(context, AuthDestination.signIn),
                  onTerms: () => _navigate(context, AuthDestination.terms),
                  onPrivacy: () => _navigate(context, AuthDestination.privacy),
                  onUaePass: () {
                    _navigate(context, AuthDestination.uaePassSignUp);
                  },
                ),
              ),
              footer: Padding(
                padding: EdgeInsets.fromLTRB(
                  32.0.w,
                  40.0.hMax,
                  32.0.w,
                  36.0.hMax,
                ),
                child: Text(
                  context.l10n.registration_privacy_note,
                  textAlign: TextAlign.center,
                  style: AuthStyles.text(
                    context,
                    AppTypography.legal,
                    color: context.colors.muted,
                  ),
                ),
              ),
            ),
          ),
    ),
  );
}
