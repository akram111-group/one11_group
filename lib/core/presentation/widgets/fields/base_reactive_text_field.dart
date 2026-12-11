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
  });
  final FormControl<String> control;
  final String label;
  final String? hint;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;
  final VoidCallback? onSubmitted;
  @override
  Widget build(BuildContext context) => ReactiveTextField<String>(
    formControl: control,
    style: context.textStyles.input,
    decoration: InputDecoration(labelText: label, hintText: hint),
    keyboardType: keyboardType,
    textInputAction: textInputAction,
    maxLines: maxLines,
    inputFormatters: inputFormatters,
    onSubmitted: (_) => onSubmitted?.call(),
  );
}
