import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/password_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../ui-models/sign_in_input.dart';
import 'auth_styles.dart';
import 'sign_in_identifier.dart';

class SignInForm extends StatelessWidget {
  const SignInForm({
    required this.form,
    required this.emailMode,
    required this.loading,
    required this.onSubmit,
    required this.onCreateAccount,
    required this.onForgotPassword,
    required this.onUaePass,
    required this.onToggleMode,
    this.biometricLabel,
    this.onBiometric,
    this.biometricIcon = Icons.fingerprint,
    super.key,
  });

  final SignInInputForm form;
  final bool emailMode;
  final bool loading;
  final VoidCallback onSubmit;
  final VoidCallback onCreateAccount;
  final VoidCallback onForgotPassword;
  final VoidCallback onUaePass;
  final VoidCallback onToggleMode;
  final String? biometricLabel;
  final VoidCallback? onBiometric;
  final IconData biometricIcon;

  @override
  Widget build(BuildContext context) {
    final assets = Assets.icons.svg.auth;
    final actionStyle = AuthStyles.text(context, AppTypography.contentAccent);
    final outlineStyle = OutlinedButton.styleFrom(
      minimumSize: Size.fromHeight(54.0.hMax),
      padding: EdgeInsets.symmetric(horizontal: 18.0.w, vertical: 14.0.hMax),
      side: BorderSide(color: context.colors.outline, width: 1.5),
      textStyle: actionStyle,
    );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.dimens.pageInset.w,
        context.dimens.spacing40.hMax,
        context.dimens.pageInset.w,
        0,
      ),
      child: AutofillGroup(
        // Save credentials only after a real successful authentication.
        onDisposeAction: AutofillContextAction.cancel,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.sign_in_title,
              style: AuthStyles.text(context, AppTypography.pageTitle),
            ),
            SizedBox(height: 8.0.hMax),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 4.0.wMin,
              children: [
                Text(
                  context.l10n.new_user,
                  style: AuthStyles.text(
                    context,
                    AppTypography.authIntro,
                    color: context.colors.secondaryText,
                  ),
                ),
                TextButton(
                  onPressed: loading ? null : onCreateAccount,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: AuthStyles.text(
                      context,
                      AppTypography.authIntro,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                  child: Text(context.l10n.create_account),
                ),
              ],
            ),
            SizedBox(height: 28.0.hMax),
            AbsorbPointer(
              absorbing: loading,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SignInIdentifier(form: form, emailMode: emailMode),
                  SizedBox(height: 12.0.hMax),
                  PasswordField(
                    key: const ValueKey('sign-in-password'),
                    control: form.passwordControl,
                    label: context.l10n.password,
                    textStyle: AuthStyles.text(context, AppTypography.input),
                    decoration: AuthStyles.field(
                      context,
                      hint: context.l10n.password,
                      icon: assets.lock,
                    ),
                    visibilityIcon: AuthAssetIcon(asset: assets.eye, size: 21),
                    textInputAction: TextInputAction.done,
                    onSubmitted: onSubmit,
                  ),
                ],
              ),
            ),
            SizedBox(height: 12.0.hMax),
            Align(
              child: TextButton(
                onPressed: loading ? null : onForgotPassword,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.only(top: 4.0.hMax),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  foregroundColor: context.colors.secondaryText,
                  textStyle: AuthStyles.text(context, AppTypography.tab),
                ),
                child: Text(context.l10n.forgot_password),
              ),
            ),
            SizedBox(height: 32.0.hMax),
            ReactiveFormConsumer(
              builder: (context, group, child) => BaseElevatedButton.primary(
                key: const ValueKey('sign-in-submit'),
                label: context.l10n.sign_in_title,
                onPressed: !loading && group.valid ? onSubmit : null,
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
            if (biometricLabel != null && onBiometric != null) ...[
              BaseElevatedButton.outline(
                key: const ValueKey('sign-in-biometric'),
                label: biometricLabel!,
                leading: Icon(biometricIcon, size: 24),
                onPressed: loading ? null : onBiometric,
                style: outlineStyle,
              ),
              SizedBox(height: 16.0.hMax),
            ],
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
              key: const ValueKey('sign-in-uae-pass'),
              label: context.l10n.continue_with_uae_pass,
              onPressed: loading ? null : onUaePass,
              leading: AuthAssetIcon(
                asset: assets.uaePass,
                size: 24,
                color: context.theme.brightness == Brightness.dark
                    ? context.colors.onSurface
                    : null,
              ),
              style: outlineStyle,
            ),
            SizedBox(height: 12.0.hMax),
            BaseElevatedButton.outline(
              key: const ValueKey('sign-in-toggle-mode'),
              label: emailMode
                  ? context.l10n.sign_in_with_phone
                  : context.l10n.sign_in_with_email,
              onPressed: loading ? null : onToggleMode,
              leading: AuthAssetIcon(
                asset: emailMode ? assets.phone : assets.email,
                size: 22,
                color: context.theme.brightness == Brightness.dark
                    ? context.colors.onSurface
                    : null,
              ),
              style: outlineStyle,
            ),
          ],
        ),
      ),
    );
  }
}
