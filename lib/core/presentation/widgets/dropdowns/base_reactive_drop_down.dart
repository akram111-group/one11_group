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
    this.decoration,
    this.icon,
    this.iconSize = 24,
    this.selectedItemBuilder,
    this.textStyle,
  });
  final FormControl<T> control;
  final String label;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final InputDecoration? decoration;
  final Widget? icon;
  final double iconSize;
  final DropdownButtonBuilder? selectedItemBuilder;
  final TextStyle? textStyle;
  @override
  Widget build(BuildContext context) => ReactiveDropdownField<T>(
    formControl: control,
    style: textStyle ?? context.textStyles.input,
    decoration: decoration ?? InputDecoration(labelText: label),
    icon: icon,
    iconSize: iconSize,
    selectedItemBuilder: selectedItemBuilder,
    items: items,
    isExpanded: true,
    onChanged: onChanged == null
        ? null
        : (control) => onChanged!(control.value),
  );
}
