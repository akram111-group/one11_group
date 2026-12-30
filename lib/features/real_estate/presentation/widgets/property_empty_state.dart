import 'package:flutter/material.dart';

import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'property_styles.dart';

/// The header, illustration and actions share a single scroll view, even with
/// large accessibility fonts or a short landscape viewport.
class PropertyEmptyState extends StatelessWidget {
  const PropertyEmptyState({
    required this.title,
    required this.description,
    required this.actionLabel,
    required this.onAction,
    this.onAdvisor,
    super.key,
  });

  final String title, description, actionLabel;
  final VoidCallback onAction;
  final VoidCallback? onAdvisor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final compact = MediaQuery.sizeOf(context).height < 600;
    final illustrationWidth = (compact ? 128.0 : 168.0).wMin;
    // A minimum height keeps the group centered without constraining wrapped
    // button labels or relying on the illustration's intrinsic height.
    return SliverLayoutBuilder(
      builder: (context, bounds) => SliverToBoxAdapter(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight:
                (bounds.viewportMainAxisExtent - bounds.precedingScrollExtent)
                    .clamp(0.0, bounds.viewportMainAxisExtent),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24.0.wMin,
              24,
              24.0.wMin,
              compact ? 24 : 72,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SvgGenImage(
                    'assets/icons/svg/real_estate/empty_listings.svg',
                  ).svg(
                    width: illustrationWidth,
                    height: illustrationWidth * 120 / 176,
                    excludeFromSemantics: true,
                  ),
                  SizedBox(height: compact ? 12 : 20),
                  Semantics(
                    header: true,
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      style: PropertyStyles.text(
                        context,
                        AppTypography.propertyDetailTitle,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 300),
                    child: Text(
                      description,
                      textAlign: TextAlign.center,
                      style: PropertyStyles.text(
                        context,
                        AppTypography.propertyDescription,
                        color: colors.secondaryText,
                      ),
                    ),
                  ),
                  SizedBox(height: compact ? 20 : 28),
                  SizedBox(
                    width: double.infinity,
                    child: BaseElevatedButton.primary(
                      key: const ValueKey('property-empty-action'),
                      label: actionLabel,
                      onPressed: onAction,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.0.wMin,
                          vertical: 14,
                        ),
                        textStyle: PropertyStyles.text(
                          context,
                          AppTypography.propertyCountry,
                          color: colors.brown950,
                        ),
                        backgroundColor: colors.gold500,
                        foregroundColor: colors.brown950,
                      ),
                    ),
                  ),
                  if (onAdvisor != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      key: const ValueKey('property-empty-advisor'),
                      onPressed: onAdvisor,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 48),
                        foregroundColor: colors.onSurface,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PropertyStyles.icon(
                            context,
                            'advisor',
                            size: 19,
                            color: colors.onSurface,
                          ),
                          SizedBox(width: 8.0.wMin),
                          Flexible(
                            child: Text(
                              context.l10n.property_talk_advisor,
                              textAlign: TextAlign.center,
                              style: PropertyStyles.text(
                                context,
                                AppTypography.propertyFilter,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
