import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../utils/ext/build_context_ext.dart';

class BaseReactiveDropDown<T> extends StatelessWidget {
  const BaseReactiveDropDown({
    super.key,
    required this.control,
    required this.label,
    required this.items,
    this.onChanged,
  });
  final FormControl<T> control;
  final String label;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  @override
  Widget build(BuildContext context) => ReactiveDropdownField<T>(
    formControl: control,
    style: context.textStyles.input,
    decoration: InputDecoration(labelText: label),
    items: items,
    isExpanded: true,
    onChanged: onChanged == null
        ? null
        : (control) => onChanged!(control.value),
  );
}
