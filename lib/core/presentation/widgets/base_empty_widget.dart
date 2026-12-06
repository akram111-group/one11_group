import 'package:flutter/material.dart';

import '../../utils/ext/build_context_ext.dart';

class BaseEmptyWidget extends StatelessWidget {
  const BaseEmptyWidget({super.key, this.message, this.action});
  final String? message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 40,
            color: context.colors.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            message ?? context.l10n.no_items_message,
            textAlign: TextAlign.center,
            style: context.bodyMedium,
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}
