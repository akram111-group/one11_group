import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/date_picker/base_reactive_date_picker.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/presentation/widgets/fields/password_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../ui-models/create_account_input.dart';
import '../ui-models/birth_date_validator.dart';
import '../ui-models/registration_password_validator.dart';
import 'auth_phone_field.dart';
import 'auth_styles.dart';
import 'registration_consent.dart';

class CreateAccountForm extends StatelessWidget {
  const CreateAccountForm({
    required this.form,
    required this.loading,
    required this.onSubmit,
    required this.onSignIn,
    required this.onTerms,
    required this.onPrivacy,
    required this.onUaePass,
    this.retrySeconds = 0,
    super.key,
  });
  final CreateAccountInputForm form;
  final bool loading;
  final int retrySeconds;
  final VoidCallback onSubmit;
  final VoidCallback onSignIn;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;
  final VoidCallback onUaePass;

  @override
  Widget build(BuildContext context) {
    final assets = Assets.icons.svg.auth;
    final input = AuthStyles.text(context, AppTypography.input);
    final action = AuthStyles.text(context, AppTypography.contentAccent);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.dimens.pageInset.w,
        40.0.hMax,
        context.dimens.pageInset.w,
        0,
      ),
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.create_account,
              style: AuthStyles.text(context, AppTypography.pageTitle),
            ),
            SizedBox(height: 8.0.hMax),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4.0.wMin,
              children: [
                Text(
                  context.l10n.already_have_account,
                  style: AuthStyles.text(
                    context,
                    AppTypography.authIntro,
                    color: context.colors.secondaryText,
                  ),
                ),
                TextButton(
                  key: const ValueKey('create-account-sign-in'),
                  onPressed: loading ? null : onSignIn,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: AuthStyles.text(
                      context,
                      AppTypography.authIntro,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                  child: Text(context.l10n.sign_in_title),
                ),
              ],
            ),
            SizedBox(height: 28.0.hMax),
            AbsorbPointer(
              absorbing: loading,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BaseReactiveTextField(
                    key: const ValueKey('create-account-name'),
                    control: form.firstNameControl,
                    label: context.l10n.first_name,
                    textStyle: input,
                    decoration: AuthStyles.field(
                      context,
                      hint: context.l10n.first_name,
                      icon: assets.registrationName,
                    ),
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.givenName],
                    autocorrect: false,
                    enableSuggestions: false,
                  ),
                  SizedBox(height: 12.0.hMax),
                  BaseReactiveTextField(
                    key: const ValueKey('create-account-last-name'),
                    control: form.lastNameControl,
                    label: context.l10n.last_name,
                    textStyle: input,
                    decoration: AuthStyles.field(
                      context,
                      hint: context.l10n.last_name,
                    ),
                    keyboardType: TextInputType.name,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.familyName],
                    autocorrect: false,
                    enableSuggestions: false,
                  ),
                  Padding(
                    padding: EdgeInsetsDirectional.only(
                      top: 6.0.hMax,
                      start: 4.0.w,
                    ),
                    child: Text(
                      context.l10n.passport_name_hint,
                      style: AuthStyles.text(
                        context,
                        AppTypography.caption,
                        color: context.colors.muted,
                      ),
                    ),
                  ),
                  SizedBox(height: 12.0.hMax),
                  ReactiveValueListenableBuilder<DateTime>(
                    formControl: form.dateOfBirthControl,
                    builder: (context, control, child) =>
                        BaseReactiveDatePicker(
                          key: const ValueKey('create-account-birth-date'),
                          control: form.dateOfBirthControl,
                          label: context.l10n.date_of_birth,
                          firstDate: DateTime(1900),
                          lastDate: DateUtils.dateOnly(DateTime.now()),
                          initialDatePickerMode: DatePickerMode.year,
                          compact: true,
                          dateFormatPattern: 'dd / MM / yyyy',
                          textStyle: input.copyWith(
                            color: control.value == null
                                ? context.colors.muted
                                : context.colors.onSurface,
                          ),
                          decoration: AuthStyles.field(
                            context,
                            icon: assets.uaeCalendar,
                          ),
                          validationMessages: {
                            BirthDateValidator.validationKey: (_) =>
                                context.l10n.birth_date_future_error,
                          },
                        ),
                  ),
                  SizedBox(height: 12.0.hMax),
                  AuthPhoneField(
                    countryControl: form.countryControl,
                    maxLength: null,
                    phoneControl: form.phoneControl,
                    phoneFieldKey: const ValueKey('create-account-phone'),
                    phoneIcon: assets.registrationPhone,
                    chevronIcon: assets.registrationChevron,
                  ),
                  SizedBox(height: 12.0.hMax),
                  BaseReactiveTextField(
                    key: const ValueKey('create-account-email'),
                    control: form.emailControl,
                    label: context.l10n.email_address,
                    textStyle: input,
                    decoration: AuthStyles.field(
                      context,
                      hint: context.l10n.email_address,
                      icon: assets.registrationEmail,
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    textDirection: TextDirection.ltr,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                    enableSuggestions: false,
                  ),
                  SizedBox(height: 12.0.hMax),
                  PasswordField(
                    key: const ValueKey('create-account-password'),
                    control: form.passwordControl,
                    label: context.l10n.registration_password_hint,
                    newPassword: true,
                    textStyle: input,
                    decoration: AuthStyles.field(
                      context,
                      hint: context.l10n.registration_password_hint,
                      icon: assets.registrationLock,
                    ),
                    visibilityIcon: AuthAssetIcon(
                      asset: assets.registrationEye,
                      size: 21,
                    ),
                    textInputAction: TextInputAction.next,
                    validationMessages: {
                      RegistrationPasswordValidator.validationKey: (_) =>
                          context.l10n.registration_password_policy,
                    },
                  ),
                  SizedBox(height: 12.0.hMax),
                  PasswordField(
                    key: const ValueKey('create-account-confirm-password'),
                    control: form.confirmPasswordControl,
                    label: context.l10n.confirm_password,
                    newPassword: true,
                    textStyle: input,
                    decoration: AuthStyles.field(
                      context,
                      hint: context.l10n.confirm_password,
                      icon: assets.registrationLock,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: onSubmit,
                    validationMessages: {
                      ValidationMessage.mustMatch: (_) =>
                          context.l10n.passwords_do_not_match,
                    },
                  ),
                  SizedBox(height: 20.0.hMax),
                  RegistrationConsent(
                    control: form.acceptedTermsControl,
                    onTerms: onTerms,
                    onPrivacy: onPrivacy,
                  ),
                ],
              ),
            ),
            if (retrySeconds > 0) ...[
              SizedBox(height: 12.0.hMax),
              Semantics(
                liveRegion: true,
                child: Text(
                  context.l10n.registration_retry_message(retrySeconds),
                  key: const ValueKey('registration-cooldown'),
                  style: AuthStyles.text(context, AppTypography.caption),
                ),
              ),
            ],
            SizedBox(height: 28.0.hMax),
            ReactiveFormConsumer(
              builder: (context, group, child) => BaseElevatedButton.primary(
                key: const ValueKey('create-account-submit'),
                label: context.l10n.continue_action,
                onPressed: group.valid && !loading && retrySeconds == 0
                    ? onSubmit
                    : null,
                loading: loading,
                style: ElevatedButton.styleFrom(
                  minimumSize: Size.fromHeight(56.0.hMax),
                  padding: EdgeInsets.symmetric(
                    horizontal: 24.0.w,
                    vertical: 15.0.hMax,
                  ),
                  textStyle: AuthStyles.text(context, AppTypography.button),
                ),
              ),
            ),
            SizedBox(height: 28.0.hMax),
            Row(
              children: [
                Expanded(
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: context.colors.outline,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.0.w),
                  child: Text(
                    context.l10n.sign_in_or,
                    style: AuthStyles.text(
                      context,
                      AppTypography.caption,
                      color: context.colors.muted,
                    ),
                  ),
                ),
                Expanded(
                  child: Divider(
                    height: 1,
                    thickness: 1,
                    color: context.colors.outline,
                  ),
                ),
              ],
            ),
            SizedBox(height: 28.0.hMax),
            BaseElevatedButton.outline(
              key: const ValueKey('create-account-uae-pass'),
              label: context.l10n.create_with_uae_pass,
              onPressed: loading ? null : onUaePass,
              leading: AuthAssetIcon(
                asset: assets.registrationUaePass,
                size: 24,
                color: context.theme.brightness == Brightness.dark
                    ? context.colors.onSurface
                    : null,
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: Size.fromHeight(54.0.hMax),
                padding: EdgeInsets.symmetric(
                  horizontal: 18.0.w,
                  vertical: 14.0.hMax,
                ),
                side: BorderSide(color: context.colors.outline, width: 1.5),
                textStyle: action,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
