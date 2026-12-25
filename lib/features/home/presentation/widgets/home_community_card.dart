import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'home_styles.dart';

class HomeCommunityCard extends StatelessWidget {
  const HomeCommunityCard({
    required this.onOpen,
    required this.onDismiss,
    required this.joined,
    this.loading = false,
    super.key,
  });
  final VoidCallback onOpen, onDismiss;
  // Null means a signed-in user's membership hasn't been confirmed.
  final bool? joined;
  final bool loading;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const ValueKey('home-community-card'),
    decoration: BoxDecoration(
      color: context.colors.homeCardSurface,
      border: Border.all(color: context.colors.homeOutline),
      borderRadius: BorderRadius.circular(AppRadius.card.r),
    ),
    child: Stack(
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(
            20.0.wMin,
            20.0.hMax,
            20.0.wMin,
            20.0.hMax,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  width: 40.0.wMin,
                  height: 40.0.wMin,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: context.colors.homeSelectedSurface,
                    shape: BoxShape.circle,
                  ),
                  child: HomeStyles.icon(
                    Assets.icons.svg.home.community,
                    size: 24,
                    color: context.colors.homeSelectedForeground,
                  ),
                ),
              ),
              SizedBox(height: 12.0.hMax),
              Padding(
                padding: EdgeInsetsDirectional.only(end: 12.0.wMin),
                child: Text(
                  switch (joined) {
                    null => context.l10n.community_browser_title,
                    true => context.l10n.community_your_communities,
                    false => context.l10n.home_join_community,
                  },
                  style: HomeStyles.text(
                    context,
                    AppTypography.modalTitle,
                    color: context.colors.onSurface,
                  ),
                ),
              ),
              SizedBox(height: 6.0.hMax),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 260.32.wMin),
                  child: Text(
                    switch (joined) {
                      null when loading => context.l10n.loading_content,
                      null => context.l10n.community_membership_error,
                      true => context.l10n.community_open_description,
                      false => context.l10n.community_join_description,
                    },
                    style: HomeStyles.text(
                      context,
                      AppTypography.bodyCompact,
                      color: context.colors.homeSupportingText,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16.0.hMax),
              BaseElevatedButton.primary(
                key: joined == null
                    ? const ValueKey('home-community-retry')
                    : const ValueKey('home-nearby'),
                label: switch (joined) {
                  null => context.l10n.retry_action,
                  true => context.l10n.community_open,
                  false => context.l10n.home_join_community,
                },
                loading: loading,
                onPressed: onOpen,
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.colors.homeFieldSurface,
                  side: BorderSide(color: context.colors.homeOutline),
                  foregroundColor: context.colors.onSurface,
                  elevation: 0,
                  minimumSize: Size.fromHeight(48.0.hMax),
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.0.wMin,
                    vertical: 12.0.hMax,
                  ),
                  textStyle: HomeStyles.text(
                    context,
                    AppTypography.contentAccent,
                    color: context.colors.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
        PositionedDirectional(
          top: 16.0.hMax,
          end: 16.0.wMin,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: IconButton(
              key: const ValueKey('home-dismiss-community'),
              tooltip: context.l10n.home_dismiss_community,
              onPressed: onDismiss,
              style: IconButton.styleFrom(
                backgroundColor: context.colors.homeFieldSurface,
                padding: EdgeInsets.all(8.5.wMin),
              ),
              icon: HomeStyles.icon(
                Assets.icons.svg.home.dismiss,
                size: 15,
                color: context.colors.homeSupportingText,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
