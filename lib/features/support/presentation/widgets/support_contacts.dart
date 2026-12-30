import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../data/services/support_contact_actions.dart';
import '../blocs/support_contacts/support_contacts_bloc.dart';
import 'support_styles.dart';

class SupportContacts extends StatelessWidget {
  const SupportContacts({required this.onOpen, super.key});
  final ValueChanged<SupportContact> onOpen;
  @override
  Widget build(BuildContext context) {
    final state = context.watch<SupportContactsBloc>().state;
    final config = state is SupportContactsFailure
        ? SupportContactConfig()
        : state.data;
    final a = Assets.icons.svg.support;
    final rows = [
      (
        SupportContact.call,
        context.l10n.support_call,
        context.l10n.support_call_detail,
        a.call,
        a.callChevron,
      ),
      if (config?.links.containsKey(SupportContact.whatsapp) == true)
        (
          SupportContact.whatsapp,
          context.l10n.support_whatsapp,
          context.l10n.support_whatsapp_detail,
          a.whatsapp,
          a.whatsappChevron,
        ),
      if (config?.email.isNotEmpty == true)
        (
          SupportContact.email,
          context.l10n.support_email,
          config!.email,
          a.email,
          a.emailChevron,
        ),
    ];
    return Material(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(AppRadius.card.r),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.0.wMin),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: context.theme.brightness == Brightness.light
                      ? context.colors.ink900Alpha12
                      : context.colors.homeOutline,
                ),
              Semantics(
                button: true,
                child: InkWell(
                  key: ValueKey('support-contact-${rows[i].$1.name}'),
                  onTap: () => onOpen(rows[i].$1),
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 14.0.hMax),
                    child: Row(
                      children: [
                        SupportStyles.icon(context, rows[i].$4, size: 24),
                        SizedBox(width: 14.0.wMin),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rows[i].$2,
                                style: SupportStyles.text(
                                  context,
                                  AppTypography.supportRowTitle,
                                ),
                              ),
                              Text(
                                rows[i].$3,
                                style: SupportStyles.text(
                                  context,
                                  AppTypography.caption,
                                  color: SupportStyles.muted(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(width: 8.0.wMin),
                        SupportStyles.icon(
                          context,
                          rows[i].$5,
                          size: 16,
                          color: SupportStyles.muted(context),
                          directional: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
