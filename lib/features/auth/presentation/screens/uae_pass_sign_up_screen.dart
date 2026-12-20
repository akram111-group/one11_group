import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../injection.dart';
import '../../domain/entities/registration_result.dart';
import '../../domain/entities/uae_pass_sign_up_details.dart';
import '../auth_destination.dart';
import '../blocs/uae_pass_sign_up_cubit.dart';
import '../ui-models/uae_pass_sign_up_input.dart';
import '../widgets/auth_legal_text.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_styles.dart';
import '../widgets/uae_pass_sign_up_form.dart';

@RoutePage()
class UaePassSignUpScreen extends StatelessWidget {
  const UaePassSignUpScreen({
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
    } else if (destination == AuthDestination.mobileSignIn) {
      // Start a fresh phone sign-in and discard unfinished signup history.
      context.router.replaceAll([const WelcomeRoute(), SignInRoute()]);
    } else if (destination == AuthDestination.signIn) {
      if (context.router.stack.any((entry) => entry.name == SignInRoute.name)) {
        context.router.popUntilRouteWithName(SignInRoute.name);
      } else {
        context.router.replace(SignInRoute());
      }
    } else {
      getIt<NavigationService>().showMessage(
        context.l10n.page_unavailable_message,
      );
    }
  }

  void _submit(BuildContext context, UaePassSignUpInputForm form) {
    if (context.read<UaePassSignUpCubit>().state.status ==
        RequestStatus.loading) {
      return;
    }
    for (final control in [
      form.emiratesIdControl,
      form.firstNameControl,
      form.lastNameControl,
      form.emailControl,
    ]) {
      control.updateValue(control.value?.trim());
    }
    form.form.markAllAsTouched();
    if (!form.form.valid) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final id = form.emiratesIdControl.value!;
    context.read<UaePassSignUpCubit>().register(
      UaePassSignUpDetails(
        emiratesId: id.isEmpty ? null : id,
        firstName: form.firstNameControl.value!,
        lastName: form.lastNameControl.value!,
        dateOfBirth: form.dateOfBirthControl.value!,
        email: form.emailControl.value!,
        callingCode: form.countryControl.value!.callingCode,
        nationalNumber: form.phoneControl.value!,
        password: form.passwordControl.value!,
        // The reference uses an explicit Register action with its legal notice,
        // rather than the checkbox on the separate regular-registration page.
        acceptedTerms: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<UaePassSignUpCubit>(),
    child: UaePassSignUpInputFormBuilder(
      model: const UaePassSignUpInput(),
      builder: (context, form, child) =>
          BlocConsumer<UaePassSignUpCubit, RequestState<RegistrationResult>>(
            listener: (context, state) {
              if (state.status == RequestStatus.failure) {
                getIt<NavigationService>().showMessage(
                  state.failure!.localizedMessage(context),
                );
              } else if (state.status == RequestStatus.success) {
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
                  context.router.replace(CreateAccountRoute());
                }
              },
              pinFooterToBottom: false,
              body: UaePassSignUpForm(
                form: form,
                loading: state.status == RequestStatus.loading,
                onSubmit: () => _submit(context, form),
                onSignIn: () => _navigate(context, AuthDestination.signIn),
                onMobileSignIn: () =>
                    _navigate(context, AuthDestination.mobileSignIn),
              ),
              footer: Padding(
                padding: EdgeInsets.fromLTRB(
                  32.0.w,
                  40.0.hMax,
                  32.0.w,
                  36.0.hMax,
                ),
                child: AuthLegalText(
                  key: const ValueKey('uae-pass-legal'),
                  prefix: context.l10n.uae_pass_legal_prefix,
                  style: AuthStyles.text(
                    context,
                    AppTypography.legal,
                    color: context.colors.muted,
                  ),
                  textAlign: TextAlign.center,
                  onTerms: () => _navigate(context, AuthDestination.terms),
                  onPrivacy: () => _navigate(context, AuthDestination.privacy),
                ),
              ),
            ),
          ),
    ),
  );
}
