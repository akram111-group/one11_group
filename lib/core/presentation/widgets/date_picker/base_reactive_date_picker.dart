import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:reactive_forms/reactive_forms.dart';

class BaseReactiveDatePicker extends StatelessWidget {
  const BaseReactiveDatePicker({
    super.key,
    required this.control,
    required this.label,
    required this.firstDate,
    required this.lastDate,
    this.decoration,
    this.textStyle,
    this.compact = false,
    this.validationMessages,
    this.dateFormatPattern,
    this.initialDatePickerMode = DatePickerMode.day,
  });
  final FormControl<DateTime> control;
  final String label;
  final DateTime firstDate;
  final DateTime lastDate;
  final InputDecoration? decoration;
  final TextStyle? textStyle;
  final bool compact;
  final Map<String, ValidationMessageFunction>? validationMessages;
  final String? dateFormatPattern;
  final DatePickerMode initialDatePickerMode;
  @override
  Widget build(BuildContext context) => ReactiveFormField<DateTime, DateTime>(
    formControl: control,
    validationMessages: validationMessages,
    builder: (field) {
      Future<void> pick() async {
        FocusManager.instance.primaryFocus?.unfocus();
        control.markAsTouched();
        var initial = field.value ?? DateTime.now();
        if (initial.isBefore(firstDate)) initial = firstDate;
        if (initial.isAfter(lastDate)) initial = lastDate;
        final value = await showDatePicker(
          context: context,
          firstDate: firstDate,
          lastDate: lastDate,
          initialDate: initial,
          helpText: label,
          initialEntryMode: DatePickerEntryMode.calendarOnly,
          initialDatePickerMode: initialDatePickerMode,
        );
        if (field.mounted && value != null) {
          field.didChange(DateUtils.dateOnly(value));
        }
      }

      final display = field.value == null
          ? label
          : dateFormatPattern == null
          ? MaterialLocalizations.of(context).formatMediumDate(field.value!)
          : DateFormat(
              dateFormatPattern,
              Localizations.localeOf(context).toLanguageTag(),
            ).format(field.value!);
      if (compact) {
        return Semantics(
          button: true,
          enabled: !control.disabled,
          label: label,
          value: field.value == null ? null : display,
          child: InkWell(
            onTap: control.disabled ? null : pick,
            child: InputDecorator(
              decoration: (decoration ?? InputDecoration()).copyWith(
                errorText: field.errorText,
                enabled: !control.disabled,
              ),
              child: ExcludeSemantics(child: Text(display, style: textStyle)),
            ),
          ),
        );
      }
      return InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: field.errorText,
        ),
        child: TextButton.icon(
          onPressed: control.disabled ? null : pick,
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(display),
        ),
      );
    },
  );
}
