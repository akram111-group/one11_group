import 'package:flutter/material.dart';

import '../../utils/ext/build_context_ext.dart';
import '../../utils/ext/screen_utils_ext.dart';

class BaseEmptyWidget extends StatelessWidget {
  const BaseEmptyWidget({super.key, this.message, this.action});
  final String? message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.0.wMin, vertical: 24.0.hMax),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 40.0.wMin,
            color: context.colors.onSurfaceVariant,
          ),
          SizedBox(height: 12.0.hMax),
          Text(
            message ?? context.l10n.no_items_message,
            textAlign: TextAlign.center,
            style: context.bodyMedium,
          ),
          if (action != null) ...[SizedBox(height: 16.0.hMax), action!],
        ],
      ),
    ),
  );
}
