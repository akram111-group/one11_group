import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../data/services/support_contact_actions.dart';
import '../blocs/support_contacts/support_contacts_bloc.dart';
import 'support_styles.dart';

class SupportVisit extends StatelessWidget {
  const SupportVisit({required this.onOpen, super.key});
  final ValueChanged<SupportContact> onOpen;
  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.support;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SupportStyles.heading(context, context.l10n.support_visit),
        SizedBox(height: 12.0.hMax),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.card.r),
          child: ColoredBox(
            color: context.colors.accountCardSurface,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: 112.0.hMax,
                  color: context.theme.brightness == Brightness.light
                      ? context.colors.ink900Alpha12
                      : context.colors.homeOutline,
                  alignment: Alignment.center,
                  child: Container(
                    width: 40.0.wMin,
                    height: 40.0.wMin,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: context.colors.gold500,
                    ),
                    child: SupportStyles.icon(
                      context,
                      a.location,
                      size: 22,
                      color: context.colors.brown950,
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.0.wMin,
                    vertical: 16.0.hMax,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.l10n.support_office,
                        style: SupportStyles.text(
                          context,
                          AppTypography.supportRowTitle,
                        ),
                      ),
                      SizedBox(height: 4.0.hMax),
                      Text(
                        context.l10n.support_address,
                        style: SupportStyles.text(
                          context,
                          AppTypography.supportAddress,
                          color: SupportStyles.muted(context),
                        ),
                      ),
                      SizedBox(height: 4.0.hMax),
                      Row(
                        children: [
                          SupportStyles.icon(
                            context,
                            a.clock,
                            size: 14,
                            color: SupportStyles.muted(context),
                          ),
                          SizedBox(width: 6.0.wMin),
                          Expanded(
                            child: Text(
                              context.l10n.support_hours,
                              style: SupportStyles.text(
                                context,
                                AppTypography.supportAddress,
                                color: SupportStyles.muted(context),
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16.0.hMax),
                      BaseElevatedButton.outline(
                        key: const ValueKey('support-directions'),
                        label: context.l10n.support_directions,
                        onPressed: () => onOpen(SupportContact.directions),
                        leading: SupportStyles.icon(
                          context,
                          a.directions,
                          size: 17,
                        ),
                        iconSpacing: 12,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.colors.onSurface,
                          side: BorderSide(
                            color: context.theme.brightness == Brightness.light
                                ? context.colors.ink900Alpha12
                                : context.colors.homeOutline,
                            width: 1.5,
                          ),
                          minimumSize: Size.fromHeight(54.0.hMax),
                          padding: EdgeInsets.symmetric(
                            horizontal: 18.0.wMin,
                            vertical: 14.0.hMax,
                          ),
                          shape: const StadiumBorder(),
                          textStyle: SupportStyles.text(
                            context,
                            AppTypography.supportRowTitle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class SupportSocialLinks extends StatelessWidget {
  const SupportSocialLinks({required this.onOpen, super.key});
  final ValueChanged<SupportContact> onOpen;

  @override
  Widget build(BuildContext context) {
    final config = context.watch<SupportContactsBloc>().state.data;
    final a = Assets.icons.svg.support;
    final socials = [
      (SupportContact.facebook, 'Facebook', a.facebook),
      (SupportContact.instagram, 'Instagram', a.instagram),
      (SupportContact.tiktok, 'TikTok', a.tiktok),
      (SupportContact.x, 'X', a.x),
      (
        SupportContact.whatsappChannel,
        context.l10n.support_channel,
        a.socialWhatsapp,
      ),
      (SupportContact.telegram, 'Telegram', a.telegram),
      (SupportContact.youtube, 'YouTube', a.youtube),
    ].where((item) => config?.links.containsKey(item.$1) == true).toList();
    if (socials.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 20.0.hMax, left: 4.0.wMin, right: 4.0.wMin),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runSpacing: 8.0.hMax,
        children: [
          for (final item in socials)
            IconButton(
              key: ValueKey('support-social-${item.$1.name}'),
              tooltip: item.$2,
              onPressed: () => onOpen(item.$1),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.all(4.0.wMin),
              icon: Container(
                width: 40.0.wMin,
                height: 40.0.wMin,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.colors.accountCardSurface,
                ),
                child: SupportStyles.icon(context, item.$3, size: 20),
              ),
            ),
        ],
      ),
    );
  }
}
