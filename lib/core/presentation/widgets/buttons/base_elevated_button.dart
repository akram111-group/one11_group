import 'package:flutter/material.dart';

class BaseElevatedButton extends StatelessWidget {
  const BaseElevatedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.outlined = false,
    this.destructive = false,
  });
  const BaseElevatedButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  }) : outlined = false,
       destructive = false;
  const BaseElevatedButton.outline({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  }) : outlined = true,
       destructive = false;
  const BaseElevatedButton.destructive({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  }) : outlined = false,
       destructive = true;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool outlined;
  final bool destructive;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final content = loading
        ? Semantics(
            label: label,
            child: const SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            ),
          )
        : Text(label);
    return outlined
        ? OutlinedButton(onPressed: loading ? null : onPressed, child: content)
        : ElevatedButton(
            onPressed: loading ? null : onPressed,
            style: destructive
                ? ElevatedButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  )
                : null,
            child: content,
          );
  }
}
