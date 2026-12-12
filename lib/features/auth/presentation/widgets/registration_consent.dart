import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../../core/presentation/widgets/buttons/base_reactive_check_box.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import 'auth_legal_text.dart';
import 'auth_styles.dart';

class RegistrationConsent extends StatelessWidget {
  const RegistrationConsent({
    required this.control,
    required this.onTerms,
    required this.onPrivacy,
    super.key,
  });
  final FormControl<bool> control;
  final VoidCallback onTerms;
  final VoidCallback onPrivacy;

  @override
  Widget build(BuildContext context) => Theme(
    data: context.theme.copyWith(
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.checkbox * 3 / 4),
        ),
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.error)
                ? context.colors.error
                : context.colors.outline,
            width: 1.5 * 3 / 4,
          ),
        ),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? context.colors.primary
              : context.colors.blackAlpha0,
        ),
        checkColor: WidgetStatePropertyAll(context.colors.onPrimary),
      ),
    ),
    child: BaseReactiveCheckBox(
      key: const ValueKey('create-account-consent'),
      control: control,
      inline: true,
      label: context.l10n.accept_terms_label,
      validationMessages: {
        ValidationMessage.requiredTrue: (_) => context.l10n.accept_terms_error,
      },
      labelWidget: AuthLegalText(
        prefix: context.l10n.registration_agree_prefix,
        style: AuthStyles.text(
          context,
          AppTypography.consent,
          color: context.colors.secondaryText,
        ),
        emphasizeLinks: true,
        onTerms: onTerms,
        onPrivacy: onPrivacy,
      ),
    ),
  );
}
