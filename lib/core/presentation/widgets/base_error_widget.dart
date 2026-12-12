import 'package:flutter/material.dart';

import '../../domain/entities/failures.dart';
import '../../utils/ext/build_context_ext.dart';
import '../../utils/ext/screen_utils_ext.dart';
import '../../utils/ext/failure_ext.dart';
import 'buttons/base_elevated_button.dart';

class BaseErrorWidget extends StatelessWidget {
  const BaseErrorWidget({super.key, this.failure, this.onRetry});
  final Failure? failure;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: 24.0.wMin, vertical: 24.0.hMax),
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
            SizedBox(height: 16.0.hMax),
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
