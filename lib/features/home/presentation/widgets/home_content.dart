import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:reactive_forms/reactive_forms.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/home_overview.dart';
import '../home_destination.dart';
import '../ui-models/home_search_input.dart';
import 'home_community_card.dart';
import 'home_service_results.dart';
import 'home_shortcuts.dart';
import 'home_styles.dart';

class HomeContent extends StatelessWidget {
  const HomeContent({
    required this.overview,
    required this.form,
    required this.quickAccessKey,
    required this.communityVisible,
    required this.onDismissCommunity,
    required this.onNavigate,
    required this.communityJoined,
    this.communityLoading = false,
    super.key,
  });
  final HomeOverview overview;
  final HomeSearchInputForm form;
  final GlobalKey quickAccessKey;
  final bool communityVisible;
  final bool? communityJoined;
  final bool communityLoading;
  final VoidCallback onDismissCommunity;
  final ValueChanged<HomeDestination> onNavigate;
  @override
  Widget build(BuildContext context) {
    final light = context.theme.brightness == Brightness.light;
    final hint = light
        ? context.colors.gray500
        : context.colors.homeSupportingText;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.field.r),
      borderSide: BorderSide(
        color: light ? context.colors.ink900Alpha7 : context.colors.homeOutline,
      ),
    );
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        context.dimens.compactPageInset.w,
        24.0.hMax,
        context.dimens.compactPageInset.w,
        24.0.hMax + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReactiveValueListenableBuilder<String>(
            formControl: form.queryControl,
            builder: (context, control, child) => BaseReactiveTextField(
              key: const ValueKey('home-search'),
              control: form.queryControl,
              label: context.l10n.home_search_hint,
              textStyle: HomeStyles.text(context, AppTypography.homeSearch),
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.search,
              onSubmitted: () => FocusManager.instance.primaryFocus?.unfocus(),
              decoration: InputDecoration(
                hintText: context.l10n.home_search_hint,
                hintStyle: HomeStyles.text(
                  context,
                  AppTypography.homeSearch,
                  color: hint,
                ),
                fillColor: context.colors.homeCardSurface,
                filled: true,
                constraints: BoxConstraints(minHeight: 51.0.hMax),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 16.0.wMin,
                  vertical: 14.0.hMax,
                ),
                border: border,
                enabledBorder: border,
                prefixIconConstraints: BoxConstraints(minWidth: 48.0.wMin),
                prefixIcon: Padding(
                  padding: EdgeInsetsDirectional.only(
                    start: 16.0.wMin,
                    end: 12.0.wMin,
                  ),
                  child: HomeStyles.icon(
                    Assets.icons.svg.home.search,
                    size: 20,
                    color: hint,
                  ),
                ),
                suffixIcon: (control.value?.isNotEmpty ?? false)
                    ? IconButton(
                        tooltip: context.l10n.home_clear_search,
                        onPressed: () => form.queryControl.updateValue(''),
                        icon: const Icon(Icons.close),
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(height: 24.0.hMax),
          HomeShortcuts(onNavigate: onNavigate),
          // Keep the source's visual gaps around a larger padded tap target.
          SizedBox(height: 29.0.hMax),
          Wrap(
            key: quickAccessKey,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12.0.wMin,
            runSpacing: 8.0.hMax,
            children: [
              Text(
                context.l10n.home_quick_access,
                style: HomeStyles.text(context, AppTypography.sectionCompact),
              ),
              BaseElevatedButton.outline(
                key: const ValueKey('home-suggestion'),
                label: context.l10n.home_suggestion,
                onPressed: () => onNavigate(HomeDestination.suggestion),
                leading: HomeStyles.icon(
                  Assets.icons.svg.home.suggestion,
                  size: 14,
                  color: context.theme.brightness == Brightness.dark
                      ? context.colors.onSurface
                      : null,
                ),
                iconSpacing: 6,
                style: OutlinedButton.styleFrom(
                  minimumSize: Size(0, 32.35.hMax),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.0.wMin,
                    vertical: 6.0.hMax,
                  ),
                  side: BorderSide(color: hint),
                  textStyle: HomeStyles.text(context, AppTypography.tag),
                ),
              ),
            ],
          ),
          SizedBox(height: 4.0.hMax),
          HomeServiceResults(overview: overview, form: form),
          if (communityVisible) ...[
            SizedBox(height: 24.0.hMax),
            HomeCommunityCard(
              joined: communityJoined,
              loading: communityLoading,
              onOpen: () => onNavigate(HomeDestination.community),
              onDismiss: onDismissCommunity,
            ),
          ],
        ],
      ),
    );
  }
}
