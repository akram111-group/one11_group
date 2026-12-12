import 'package:flutter/material.dart';

import '../../../utils/ext/screen_utils_ext.dart';

class BaseElevatedButton extends StatelessWidget {
  const BaseElevatedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.outlined = false,
    this.destructive = false,
    this.style,
    this.leading,
  });
  const BaseElevatedButton.primary({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.style,
    this.leading,
  }) : outlined = false,
       destructive = false;
  const BaseElevatedButton.outline({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.style,
    this.leading,
  }) : outlined = true,
       destructive = false;
  const BaseElevatedButton.destructive({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.style,
    this.leading,
  }) : outlined = false,
       destructive = true;
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool outlined;
  final bool destructive;
  final ButtonStyle? style;
  final Widget? leading;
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
        : leading == null
        ? Text(label)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              leading!,
              SizedBox(width: 12.0.wMin),
              Flexible(child: Text(label, textAlign: TextAlign.center)),
            ],
          );
    return outlined
        ? OutlinedButton(
            onPressed: loading ? null : onPressed,
            style: style,
            child: content,
          )
        : ElevatedButton(
            onPressed: loading ? null : onPressed,
            style: destructive
                ? ElevatedButton.styleFrom(
                    backgroundColor: colors.error,
                    foregroundColor: colors.onError,
                  ).merge(style)
                : style,
            child: content,
          );
  }
}
