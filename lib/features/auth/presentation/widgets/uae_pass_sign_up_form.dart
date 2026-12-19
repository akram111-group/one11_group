import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/presentation/widgets/fields/password_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../ui-models/uae_pass_sign_up_input.dart';
import 'auth_phone_field.dart';
import 'auth_styles.dart';
import 'uae_pass_about_fields.dart';

class UaePassSignUpForm extends StatelessWidget {
  const UaePassSignUpForm({
    required this.form,
    required this.loading,
    required this.onSubmit,
    required this.onSignIn,
    required this.onMobileSignIn,
    super.key,
  });
  final UaePassSignUpInputForm form;
  final bool loading;
  final VoidCallback onSubmit;
  final VoidCallback onSignIn;
  final VoidCallback onMobileSignIn;

  @override
  Widget build(BuildContext context) {
    final assets = Assets.icons.svg.auth;
    final input = AuthStyles.text(context, AppTypography.input);
    final action = AuthStyles.text(context, AppTypography.contentAccent);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(24.0.w, 40.0.hMax, 24.0.w, 0),
      child: AutofillGroup(
        onDisposeAction: AutofillContextAction.cancel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.uae_pass_sign_up_title,
              style: AuthStyles.text(context, AppTypography.pageTitle),
            ),
            SizedBox(height: 8.0.hMax),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4.0.wMin,
              children: [
                Text(
                  context.l10n.already_registered,
                  style: AuthStyles.text(
                    context,
                    AppTypography.authIntro,
                    color: context.colors.secondaryText,
                  ),
                ),
                TextButton(
                  key: const ValueKey('uae-pass-sign-in'),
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
                  _SectionLabel(text: context.l10n.about_you_section),
                  SizedBox(height: 12.0.hMax),
                  UaePassAboutFields(form: form),
                  SizedBox(height: 28.0.hMax),
                  _SectionLabel(text: context.l10n.contact_section),
                  SizedBox(height: 12.0.hMax),
                  BaseReactiveTextField(
                    key: const ValueKey('uae-pass-email'),
                    control: form.emailControl,
                    label: context.l10n.email_address,
                    textStyle: input,
                    decoration: AuthStyles.field(
                      context,
                      hint: context.l10n.email_address,
                      icon: assets.uaeEmail,
                    ),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    textDirection: TextDirection.ltr,
                    autofillHints: const [AutofillHints.email],
                    autocorrect: false,
                    enableSuggestions: false,
                  ),
                  SizedBox(height: 12.0.hMax),
                  AuthPhoneField(
                    countryControl: form.countryControl,
                    phoneControl: form.phoneControl,
                    phoneFieldKey: const ValueKey('uae-pass-phone'),
                    phoneIcon: assets.uaePhoneField,
                    chevronIcon: assets.uaeCountryChevron,
                  ),
                  SizedBox(height: 28.0.hMax),
                  _SectionLabel(text: context.l10n.password_section),
                  SizedBox(height: 12.0.hMax),
                  PasswordField(
                    key: const ValueKey('uae-pass-password'),
                    control: form.passwordControl,
                    newPassword: true,
                    label: context.l10n.registration_password_hint,
                    textStyle: input,
                    decoration: AuthStyles.field(
                      context,
                      hint: context.l10n.registration_password_hint,
                      icon: assets.uaePassword,
                    ),
                    visibilityIcon: AuthAssetIcon(
                      asset: assets.uaePasswordEye,
                      size: 21,
                    ),
                    textInputAction: TextInputAction.next,
                    validationMessages: {
                      ValidationMessage.minLength: (_) =>
                          context.l10n.registration_password_error,
                    },
                  ),
                  SizedBox(height: 12.0.hMax),
                  PasswordField(
                    key: const ValueKey('uae-pass-confirm-password'),
                    control: form.confirmPasswordControl,
                    newPassword: true,
                    label: context.l10n.confirm_password,
                    textStyle: input,
                    decoration: AuthStyles.field(
                      context,
                      hint: context.l10n.confirm_password,
                      icon: assets.uaeConfirmPassword,
                    ),
                    visibilityIcon: AuthAssetIcon(
                      asset: assets.uaeConfirmEye,
                      size: 21,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: onSubmit,
                    validationMessages: {
                      ValidationMessage.mustMatch: (_) =>
                          context.l10n.passwords_do_not_match,
                    },
                  ),
                ],
              ),
            ),
            SizedBox(height: 28.0.hMax),
            BaseElevatedButton.primary(
              key: const ValueKey('uae-pass-register'),
              label: context.l10n.register_action,
              onPressed: onSubmit,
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
              key: const ValueKey('uae-pass-mobile-sign-in'),
              label: context.l10n.sign_in_with_phone,
              onPressed: loading ? null : onMobileSignIn,
              leading: AuthAssetIcon(
                asset: assets.uaeMobileSignIn,
                size: 22,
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsetsDirectional.only(start: 4.0.w),
    child: Text(
      text,
      style: AuthStyles.text(
        context,
        AppTypography.authSectionLabel,
        color: context.colors.muted,
      ),
    ),
  );
}
