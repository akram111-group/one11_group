import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import '../../../../core/presentation/routes/app_router.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/citizenship_programme.dart';
import 'citizenship_styles.dart';

/// An explicit availability state until the supplied form reference is accessible.
/// Never creates an application or makes an automated eligibility decision.
abstract final class CitizenshipActions {
  static Future<void> application(
    BuildContext context,
    CitizenshipCountry country,
  ) => _entry(context, country: country, qualification: false);
  static Future<void> qualify(
    BuildContext context, {
    CitizenshipCountry? country,
  }) => _entry(context, country: country, qualification: true);
  static Future<void> adviser(
    BuildContext context, {
    CitizenshipCountry? country,
  }) => context.router.root.push(
    SupportRoute(
      initialMessage: context.l10n.citizenship_adviser_draft(
        country == null
            ? context.l10n.home_citizenship
            : CitizenshipStyles.label(context, country.name),
      ),
    ),
  );
  static Future<void> _entry(
    BuildContext context, {
    CitizenshipCountry? country,
    required bool qualification,
  }) async {
    final contact = await BaseSheet.show<bool>(
      context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            qualification
                ? context.l10n.citizenship_qualification_title
                : context.l10n.citizenship_application_title,
            style: CitizenshipStyles.text(
              context,
              AppTypography.citizenshipSheetHeading,
            ),
          ),
          SizedBox(height: 12.0.hMax),
          Text(
            qualification
                ? context.l10n.citizenship_qualify_pending
                : context.l10n.citizenship_application_pending,
            style: CitizenshipStyles.text(
              context,
              AppTypography.citizenshipBody,
              color: context.colors.secondaryText,
            ),
          ),
          SizedBox(height: 20.0.hMax),
          BaseElevatedButton.primary(
            label: context.l10n.citizenship_adviser,
            onPressed: () => Navigator.of(sheet).pop(true),
          ),
        ],
      ),
    );
    if (context.mounted && contact == true) {
      await adviser(context, country: country);
    }
  }
}
