import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

import '../../../utils/ext/build_context_ext.dart';
import '../base_sheet/base_sheet.dart';
import 'searchable_option_list.dart';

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
    this.searchTerms,
    this.optionLabel,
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
  final Iterable<String> Function(T? value)? searchTerms;
  final String Function(T? value)? optionLabel;

  Future<void> _choose(BuildContext context) async {
    if (!control.enabled) return;
    final selected = await BaseSheet.show<DropdownMenuItem<T>>(
      context,
      useRootNavigator: true,
      scrollable: false,
      builder: (context) => SearchableOptionList<DropdownMenuItem<T>>(
        items: items,
        header: Text(label, style: context.textStyles.titleMedium),
        searchTerms: (item) =>
            searchTerms?.call(item.value) ??
            [
              if (item.child is Text) (item.child as Text).data ?? '',
              item.value?.toString() ?? '',
            ],
        itemBuilder: (context, item) => ListTile(
          enabled: item.enabled,
          selected: item.value == control.value,
          title: optionLabel == null
              ? item.child
              : Text(optionLabel!(item.value)),
          trailing: item.value == control.value
              ? const Icon(Icons.check)
              : null,
          onTap: item.enabled ? () => Navigator.of(context).pop(item) : null,
        ),
      ),
    );
    if (!context.mounted || !control.enabled || selected == null) return;
    control.updateValue(selected.value);
    control.markAsDirty();
    control.markAsTouched();
    onChanged?.call(selected.value);
  }

  @override
  Widget build(BuildContext context) {
    final field = ReactiveDropdownField<T>(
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
    if (searchTerms == null && items.length < 8) return field;
    return ReactiveValueListenableBuilder<T>(
      formControl: control,
      builder: (context, _, _) => Semantics(
        button: true,
        enabled: control.enabled,
        label: label,
        value: optionLabel?.call(control.value) ?? control.value?.toString(),
        excludeSemantics: true,
        onTap: control.enabled ? () => _choose(context) : null,
        child: InkWell(
          excludeFromSemantics: true,
          onTap: control.enabled ? () => _choose(context) : null,
          child: ExcludeFocus(child: IgnorePointer(child: field)),
        ),
      ),
    );
  }
}
