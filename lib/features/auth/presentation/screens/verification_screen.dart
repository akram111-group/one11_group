import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/routes/navigation_service.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../../core/utils/forms/formatters/latin_digits_input_formatter.dart';
import '../../../../injection.dart';
import '../../domain/entities/sign_in_result.dart';
import '../blocs/verification_cubit.dart';
import '../ui-models/verification_input.dart';
import '../widgets/auth_scaffold.dart';
import '../widgets/auth_styles.dart';

@RoutePage()
class VerificationScreen extends StatelessWidget {
  const VerificationScreen({
    required this.challenge,
    this.onAuthenticated,
    super.key,
  });
  final SignInVerificationRequired challenge;
  final VoidCallback? onAuthenticated;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => getIt<VerificationCubit>(param1: challenge),
    child: VerificationInputFormBuilder(
      model: const VerificationInput(),
      builder: (context, form, child) =>
          BlocConsumer<VerificationCubit, RequestState<SignInResult>>(
            listener: (context, state) {
              if (state.status == RequestStatus.failure) {
                getIt<NavigationService>().showMessage(
                  state.failure!.localizedMessage(context),
                );
              } else if (state.status == RequestStatus.success) {
                switch (state.data!) {
                  case SignInAuthenticated():
                    TextInput.finishAutofillContext();
                    if (onAuthenticated case final callback?) {
                      callback();
                    } else {
                      context.router.replaceAll([const HomeRoute()]);
                    }
                  case SignInVerificationRequired():
                    form.codeControl.reset(value: '');
                    getIt<NavigationService>().showMessage(
                      context.l10n.otp_resent_message,
                    );
                }
              }
            },
            builder: (context, state) {
              final busy = state.status == RequestStatus.loading;
              final cubit = context.read<VerificationCubit>();
              void submit() {
                form.form.markAllAsTouched();
                if (form.form.valid && !busy) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  cubit.verify(form.codeControl.value!);
                }
              }

              return AuthScaffold(
                onBack: () => context.router.maybePop(),
                pinFooterToBottom: false,
                footer: const SizedBox.shrink(),
                body: Padding(
                  padding: EdgeInsets.all(context.dimens.pageInset.wMin),
                  child: AutofillGroup(
                    onDisposeAction: AutofillContextAction.cancel,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.l10n.otp_title,
                          style: AuthStyles.text(
                            context,
                            AppTypography.pageTitle,
                          ),
                        ),
                        SizedBox(height: 12.0.hMax),
                        Text(
                          context.l10n.otp_destination_message(
                            challenge.destination,
                          ),
                          key: const ValueKey('otp-destination'),
                          style: AuthStyles.text(context, AppTypography.body),
                        ),
                        SizedBox(height: 24.0.hMax),
                        AbsorbPointer(
                          absorbing: busy,
                          child: BaseReactiveTextField(
                            key: const ValueKey('otp-code'),
                            control: form.codeControl,
                            label: context.l10n.otp_code_label,
                            textStyle: AuthStyles.text(
                              context,
                              AppTypography.input,
                            ),
                            decoration: AuthStyles.field(
                              context,
                              hint: context.l10n.otp_code_label,
                            ),
                            textDirection: TextDirection.ltr,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            autocorrect: false,
                            enableSuggestions: false,
                            inputFormatters: [
                              const LatinDigitsInputFormatter(),
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6),
                            ],
                            validationMessages: {
                              ValidationMessage.pattern: (_) =>
                                  context.l10n.otp_invalid_message,
                            },
                            onSubmitted: submit,
                          ),
                        ),
                        SizedBox(height: 24.0.hMax),
                        ReactiveFormConsumer(
                          builder: (context, group, child) =>
                              BaseElevatedButton.primary(
                                key: const ValueKey('otp-verify'),
                                label: context.l10n.otp_verify_action,
                                onPressed: !busy && group.valid ? submit : null,
                                loading: busy && !cubit.resending,
                              ),
                        ),
                        SizedBox(height: 12.0.hMax),
                        TextButton(
                          key: const ValueKey('otp-resend'),
                          onPressed: busy
                              ? null
                              : () {
                                  FocusManager.instance.primaryFocus?.unfocus();
                                  cubit.resend();
                                },
                          child: busy && cubit.resending
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(context.l10n.otp_resend_action),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
    ),
  );
}
