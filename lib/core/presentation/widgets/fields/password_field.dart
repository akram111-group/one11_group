import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../utils/ext/build_context_ext.dart';

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.control,
    required this.label,
    this.newPassword = false,
    this.decoration,
    this.textStyle,
    this.visibilityIcon,
    this.textInputAction,
    this.onSubmitted,
    this.validationMessages,
    this.showErrors,
  });
  final ShowErrorsFunction<String>? showErrors;
  final FormControl<String> control;
  final String label;
  final bool newPassword;
  final InputDecoration? decoration;
  final TextStyle? textStyle;
  final Widget? visibilityIcon;
  final TextInputAction? textInputAction;
  final VoidCallback? onSubmitted;
  final Map<String, ValidationMessageFunction>? validationMessages;
  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _obscure = true;
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ReactiveTextField<String>(
      formControl: widget.control,
      showErrors: widget.showErrors,
      validationMessages: widget.validationMessages,
      style: widget.textStyle ?? context.textStyles.input,
      obscureText: _obscure,
      autocorrect: false,
      enableSuggestions: false,
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.left,
      keyboardType: TextInputType.visiblePassword,
      autofillHints: [
        widget.newPassword ? AutofillHints.newPassword : AutofillHints.password,
      ],
      textInputAction: widget.textInputAction,
      onSubmitted: (_) => widget.onSubmitted?.call(),
      decoration:
          (widget.decoration ?? InputDecoration(labelText: widget.label))
              .copyWith(
                suffixIcon: IconButton(
                  tooltip: _obscure
                      ? context.l10n.show_password_action
                      : context.l10n.hide_password_action,
                  icon: _obscure && widget.visibilityIcon != null
                      ? widget.visibilityIcon!
                      : Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
    ),
  );
}
