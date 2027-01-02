import 'package:flutter/material.dart';
import '../../../../core/utils/ext/build_context_ext.dart';

class IntakeChoices<T> extends StatelessWidget {
  const IntakeChoices({
    required this.prefix,
    required this.choices,
    required this.value,
    required this.onChanged,
    super.key,
  });
  final String prefix;
  final Map<T, String> choices;
  final T? value;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 4,
    children: [
      for (final entry in choices.entries)
        ChoiceChip(
          key: ValueKey(
            '$prefix-${entry.key is Enum ? (entry.key as Enum).name : entry.key}',
          ),
          label: Text(entry.value),
          labelStyle: context.titleSmall?.copyWith(
            color: value == entry.key
                ? context.colors.onPrimary
                : context.colors.onSurface,
          ),
          selected: value == entry.key,
          selectedColor: context.colors.primary,
          backgroundColor: context.colors.accountCardSurface,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          showCheckmark: false,
          onSelected: onChanged == null ? null : (_) => onChanged!(entry.key),
        ),
    ],
  );
}
