import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/visa_selection.dart';
import 'visa_styles.dart';

class _Choice {
  const _Choice(this.id);
  final String? id;
}

class VisaCountrySelector extends StatelessWidget {
  const VisaCountrySelector({
    required this.field,
    required this.choices,
    required this.country,
    required this.onSelected,
    this.enabled = true,
    super.key,
  });
  final VisaField field;
  final List<VisaCountry> choices;
  final VisaCountry? country;
  final ValueChanged<String?> onSelected;
  final bool enabled;
  String label(BuildContext context) => switch (field) {
    VisaField.passport => context.l10n.visa_passport,
    VisaField.residency => context.l10n.visa_residency,
    VisaField.destination => context.l10n.visa_destination,
  };
  Future<void> _choose(BuildContext context) async {
    final result = await BaseSheet.show<_Choice>(
      context,
      useRootNavigator: true,
      builder: (context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              label(context),
              style: VisaStyles.text(
                context,
                AppTypography.accountDetailsTitle,
              ),
            ),
          ),
          SizedBox(height: 12.0.hMax),
          if (field == VisaField.residency)
            ListTile(
              key: const ValueKey('visa-choice-none'),
              title: Text(context.l10n.visa_none),
              selected: country == null,
              onTap: () => Navigator.of(context).pop(const _Choice(null)),
            ),
          for (final choice in choices)
            ListTile(
              key: ValueKey('visa-choice-${choice.id}'),
              leading: ExcludeSemantics(
                child: Text(
                  choice.flag,
                  style: VisaStyles.text(context, AppTypography.visaFlag),
                ),
              ),
              title: Text(
                choice.label(Directionality.of(context) == TextDirection.rtl),
              ),
              selected: country?.id == choice.id,
              onTap: () => Navigator.of(context).pop(_Choice(choice.id)),
            ),
        ],
      ),
    );
    if (context.mounted && enabled && result != null) {
      onSelected(result.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final optional = field == VisaField.residency;
    final canChoose = enabled && (choices.isNotEmpty || optional);
    final value =
        country?.label(Directionality.of(context) == TextDirection.rtl) ??
        (optional ? context.l10n.visa_none : context.l10n.visa_choose);
    final chevron = switch (field) {
      VisaField.passport => Assets.icons.svg.visa.passportChevron,
      VisaField.residency => Assets.icons.svg.visa.residencyChevron,
      VisaField.destination => Assets.icons.svg.visa.destinationChevron,
    };
    return Semantics(
      key: ValueKey('visa-${field.name}-semantics'),
      excludeSemantics: true,
      button: true,
      enabled: canChoose,
      onTap: canChoose ? () => _choose(context) : null,
      label: label(context),
      value: value,
      child: Material(
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(14.0.r),
        child: InkWell(
          key: ValueKey('visa-${field.name}'),
          onTap: canChoose ? () => _choose(context) : null,
          borderRadius: BorderRadius.circular(14.0.r),
          child: Container(
            constraints: BoxConstraints(minHeight: 56.0.hMax),
            padding: EdgeInsets.symmetric(
              horizontal: 17.5.wMin,
              vertical: 7.375.hMax,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 28.0.wMin,
                  child: Center(
                    child: optional
                        ? VisaStyles.icon(
                            context,
                            Assets.icons.svg.visa.residency,
                            size: 28,
                          )
                        : Text(
                            country?.flag ?? '',
                            style: VisaStyles.text(
                              context,
                              AppTypography.visaFlag,
                            ),
                          ),
                  ),
                ),
                SizedBox(width: 12.0.wMin),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label(context),
                        style: VisaStyles.text(
                          context,
                          AppTypography.visaFieldLabel,
                          color: context.colors.accountSupportingText,
                        ),
                      ),
                      Text(
                        value,
                        style: VisaStyles.text(
                          context,
                          AppTypography.visaFieldValue,
                          color: country == null
                              ? context.colors.accountSupportingText
                              : context.colors.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 12.0.wMin),
                VisaStyles.icon(context, chevron, directional: true),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
