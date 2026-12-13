import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/community_setup.dart';
import 'community_styles.dart';

class CommunitySelector extends StatelessWidget {
  const CommunitySelector({
    required this.control,
    required this.label,
    required this.choices,
    required this.icon,
    required this.chevron,
    super.key,
  });
  final FormControl<String> control;
  final String label;
  final List<CommunityChoice> choices;
  final SvgGenImage icon, chevron;
  Future<void> _choose(BuildContext context) async {
    if (!control.enabled) return;
    final selected = await BaseSheet.show<String>(
      context,
      useRootNavigator: true,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              label,
              style: CommunityStyles.text(
                context,
                AppTypography.communityTitle,
              ),
            ),
          ),
          SizedBox(height: 12.0.hMax),
          if (choices.isEmpty)
            Text(context.l10n.community_no_choices, style: context.bodyMedium),
          for (final choice in choices)
            ListTile(
              key: ValueKey('community-choice-${choice.id}'),
              title: Text(
                choice.label(Directionality.of(context) == TextDirection.rtl),
              ),
              selected: choice.id == control.value,
              trailing: choice.id == control.value
                  ? CommunityStyles.icon(
                      context,
                      Assets.icons.svg.community.join,
                      size: 18,
                    )
                  : null,
              onTap: () => Navigator.of(context).pop(choice.id),
            ),
        ],
      ),
    );
    if (context.mounted && control.enabled && selected != null) {
      control.updateValue(selected);
    }
  }

  @override
  Widget build(BuildContext context) => ReactiveValueListenableBuilder<String>(
    formControl: control,
    builder: (context, control, _) {
      final selected = choices
          .where((choice) => choice.id == control.value)
          .firstOrNull;
      return Semantics(
        button: true,
        label: label,
        value: selected?.label(Directionality.of(context) == TextDirection.rtl),
        child: Material(
          color: context.colors.accountCardSurface,
          borderRadius: BorderRadius.circular(AppRadius.search.r),
          child: InkWell(
            onTap: control.enabled ? () => _choose(context) : null,
            borderRadius: BorderRadius.circular(AppRadius.search.r),
            child: Container(
              constraints: BoxConstraints(minHeight: 56.0.hMax),
              padding: EdgeInsets.symmetric(
                horizontal: 16.0.wMin,
                vertical: 8.0.hMax,
              ),
              child: Row(
                children: [
                  CommunityStyles.icon(context, icon),
                  SizedBox(width: 12.0.wMin),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: CommunityStyles.text(
                            context,
                            AppTypography.communityChoiceLabel,
                            color: context.colors.accountSupportingText,
                          ),
                        ),
                        Text(
                          selected?.label(
                                Directionality.of(context) == TextDirection.rtl,
                              ) ??
                              context.l10n.community_choose,
                          style: CommunityStyles.text(
                            context,
                            AppTypography.communityChoiceValue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: 12.0.wMin),
                  CommunityStyles.icon(context, chevron, size: 16),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
