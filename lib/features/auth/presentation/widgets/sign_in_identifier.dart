import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../ui-models/sign_in_input.dart';
import 'auth_phone_field.dart';
import 'auth_styles.dart';

class SignInIdentifier extends StatelessWidget {
  const SignInIdentifier({
    required this.form,
    required this.emailMode,
    super.key,
  });

  final SignInInputForm form;
  final bool emailMode;

  @override
  Widget build(BuildContext context) {
    final assets = Assets.icons.svg.auth;
    final inputStyle = AuthStyles.text(context, AppTypography.input);
    if (emailMode) {
      return BaseReactiveTextField(
        key: const ValueKey('sign-in-email'),
        control: form.emailControl,
        label: context.l10n.email_address,
        textStyle: inputStyle,
        decoration: AuthStyles.field(
          context,
          hint: context.l10n.email_address,
          icon: assets.email,
        ),
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.email, AutofillHints.username],
        autocorrect: false,
        enableSuggestions: false,
        textDirection: TextDirection.ltr,
      );
    }

    return AuthPhoneField(
      maxLength: null,
      countryControl: form.countryControl,
      phoneControl: form.phoneControl,
      phoneFieldKey: const ValueKey('sign-in-phone'),
    );
  }
}
