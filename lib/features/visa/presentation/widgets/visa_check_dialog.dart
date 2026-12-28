import 'package:flutter/material.dart';

import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/utils/ext/failure_ext.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/visa_selection.dart';
import 'visa_result_header.dart';
import 'visa_styles.dart';

class VisaCheckDialog extends StatelessWidget {
  const VisaCheckDialog._({required this.request, this.failure});
  final VisaCheckRequest request;
  final Failure? failure;

  static Future<bool> show(
    BuildContext context, {
    required VisaCheckRequest request,
    Failure? failure,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => VisaCheckDialog._(request: request, failure: failure),
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l = context.l10n;
    final buttonStyle = ElevatedButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      textStyle: VisaStyles.text(context, AppTypography.visaRequirementTitle),
      shape: const StadiumBorder(),
    );
    final failed = failure != null;
    return Dialog(
      key: ValueKey(failed ? 'visa-check-error' : 'visa-results-unavailable'),
      backgroundColor: colors.homeCardSurface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r24),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(22.0.wMin, 28, 22.0.wMin, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Assets.icons.svg.visa.routeUnavailable.svg(
                height: 92.0.wMin,
                fit: BoxFit.contain,
                excludeFromSemantics: true,
              ),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                liveRegion: true,
                child: Text(
                  failed ? l.visa_check_failed : l.visa_results_unavailable,
                  textAlign: TextAlign.center,
                  style: VisaStyles.text(
                    context,
                    AppTypography.visaResultTitle,
                  ).copyWith(fontSize: 20),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                failure?.localizedMessage(context) ?? l.visa_unavailable_hint,
                textAlign: TextAlign.center,
                style: VisaStyles.text(
                  context,
                  AppTypography.visaRequirementBody,
                  color: colors.secondaryText,
                ).copyWith(fontWeight: FontWeight.w400),
              ),
              const SizedBox(height: 18),
              Container(
                padding: EdgeInsets.symmetric(
                  vertical: 12,
                  horizontal: 10.0.wMin,
                ),
                decoration: BoxDecoration(
                  color: colors.homeBackground,
                  borderRadius: BorderRadius.circular(AppRadius.r14),
                ),
                child: VisaRouteSummary(request: request, centered: true),
              ),
              const SizedBox(height: 24),
              BaseElevatedButton.primary(
                key: ValueKey(failed ? 'visa-retry' : 'visa-contact-support'),
                label: failed ? l.retry_action : l.visa_contact_support,
                leading: failed
                    ? const Icon(Icons.refresh_rounded, size: 20)
                    : VisaStyles.icon(
                        context,
                        Assets.icons.svg.visa.applyHelp,
                        size: 18,
                        color: colors.brown950,
                      ),
                iconSpacing: 8,
                onPressed: () => Navigator.of(context).pop(true),
                style: buttonStyle,
              ),
              const SizedBox(height: 4),
              TextButton(
                key: const ValueKey('visa-dialog-close'),
                onPressed: () => Navigator.of(context).pop(false),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  foregroundColor: colors.onSurface,
                  textStyle: VisaStyles.text(
                    context,
                    AppTypography.visaRequirementTitle,
                  ),
                ),
                child: Text(MaterialLocalizations.of(context).closeButtonLabel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
