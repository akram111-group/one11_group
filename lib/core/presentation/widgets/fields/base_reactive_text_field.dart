import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../utils/ext/build_context_ext.dart';

/// Bind to a generated input ui-model's control.
class BaseReactiveTextField extends StatelessWidget {
  const BaseReactiveTextField({
    super.key,
    required this.control,
    required this.label,
    this.hint,
    this.keyboardType,
    this.textInputAction,
    this.maxLines = 1,
    this.inputFormatters,
    this.onSubmitted,
    this.decoration,
    this.textStyle,
    this.autofillHints,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.textDirection,
    this.validationMessages,
  });
  final FormControl<String> control;
  final Map<String, ValidationMessageFunction>? validationMessages;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final VoidCallback? onSubmitted;
  final InputDecoration? decoration;
  final TextStyle? textStyle;
  final Iterable<String>? autofillHints;
  final bool autocorrect;
  final bool enableSuggestions;
  final TextDirection? textDirection;
  @override
  Widget build(BuildContext context) {
    final field = ReactiveTextField<String>(
      formControl: control,
      validationMessages: validationMessages,
      style: textStyle ?? context.textStyles.input,
      decoration:
          decoration ?? InputDecoration(labelText: label, hintText: hint),
      autofillHints: autofillHints,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      textDirection: textDirection,
      textAlign: textDirection == TextDirection.ltr
          ? TextAlign.left
          : TextAlign.start,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      maxLines: maxLines,
      inputFormatters: inputFormatters,
      onSubmitted: (_) => onSubmitted?.call(),
    );
    return textDirection == TextDirection.ltr
        ? Directionality(textDirection: TextDirection.ltr, child: field)
        : field;
  }
}
