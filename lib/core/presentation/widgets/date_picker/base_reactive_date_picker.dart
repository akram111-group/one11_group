import 'package:flutter/material.dart';
import 'package:reactive_forms/reactive_forms.dart';

class BaseReactiveDatePicker extends StatelessWidget {
  const BaseReactiveDatePicker({
    super.key,
    required this.control,
    required this.label,
    required this.firstDate,
    required this.lastDate,
  });
  final FormControl<DateTime> control;
  final String label;
  final DateTime firstDate;
  final DateTime lastDate;
  @override
  Widget build(BuildContext context) => ReactiveFormField<DateTime, DateTime>(
    formControl: control,
    builder: (field) => InputDecorator(
      decoration: InputDecoration(labelText: label, errorText: field.errorText),
      child: TextButton.icon(
        onPressed: control.disabled
            ? null
            : () async {
                control.markAsTouched();
                var initial = field.value ?? DateTime.now();
                if (initial.isBefore(firstDate)) initial = firstDate;
                if (initial.isAfter(lastDate)) initial = lastDate;
                final value = await showDatePicker(
                  context: context,
                  firstDate: firstDate,
                  lastDate: lastDate,
                  initialDate: initial,
                );
                if (field.mounted && value != null) field.didChange(value);
              },
        icon: const Icon(Icons.calendar_today_outlined),
        label: Text(
          field.value == null
              ? label
              : MaterialLocalizations.of(
                  context,
                ).formatMediumDate(field.value!),
        ),
      ),
    ),
  );
}
