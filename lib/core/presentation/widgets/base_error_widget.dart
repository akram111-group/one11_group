import 'package:flutter/material.dart';

import '../../domain/entities/failures.dart';
import '../../utils/ext/build_context_ext.dart';
import '../../utils/ext/failure_ext.dart';
import 'buttons/base_elevated_button.dart';

class BaseErrorWidget extends StatelessWidget {
  const BaseErrorWidget({super.key, this.failure, this.onRetry});
  final Failure? failure;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            failure?.localizedMessage(context) ??
                context.l10n.something_went_wrong_message,
            textAlign: TextAlign.center,
            style: context.bodyMedium,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            BaseElevatedButton(
              label: context.l10n.retry_action,
              onPressed: onRetry,
            ),
          ],
        ],
      ),
    ),
  );
}
