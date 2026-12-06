import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

class BaseReactiveCheckBox extends StatelessWidget {
  const BaseReactiveCheckBox({
    super.key,
    required this.control,
    required this.label,
  });
  final FormControl<bool> control;
  final String label;
  @override
  Widget build(BuildContext context) => ReactiveCheckboxListTile(
    formControl: control,
    title: Text(label),
    controlAffinity: ListTileControlAffinity.leading,
    contentPadding: EdgeInsets.zero,
  );
}
