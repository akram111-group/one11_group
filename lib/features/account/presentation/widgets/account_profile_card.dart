import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/account_overview.dart';
import 'account_styles.dart';
import 'account_avatar.dart';

class AccountProfileCard extends StatelessWidget {
  const AccountProfileCard({
    required this.overview,
    required this.guest,
    required this.onTap,
    super.key,
  });
  final AccountOverview overview;
  final bool guest;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name = overview.name.trim();
    return Material(
      color: context.colors.accountCardSurface,
      borderRadius: BorderRadius.circular(AppRadius.card.r),
      clipBehavior: Clip.antiAlias,
      child: Semantics(
        button: true,
        child: InkWell(
          key: const ValueKey('account-profile-card'),
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(16.0.wMin),
            child: Row(
              children: [
                AccountAvatar(
                  name: guest ? '' : overview.name,
                  avatar: overview.avatar,
                ),
                SizedBox(width: 16.0.wMin),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        guest
                            ? context.l10n.sign_in_title
                            : name.isEmpty
                            ? context.l10n.account_personal_details
                            : name,
                        style: AccountStyles.text(
                          context,
                          AppTypography.accountName,
                        ),
                      ),
                      if (guest)
                        Text(
                          context.l10n.account_guest_description,
                          style: AccountStyles.text(
                            context,
                            AppTypography.accountDetail,
                            color: context.colors.accountSupportingText,
                          ),
                        ),
                      if (!guest && overview.verifiedWithUaePass) ...[
                        SizedBox(height: 4.0.hMax),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: 1.0.hMax),
                              child: AccountStyles.icon(
                                context,
                                Assets.icons.svg.account.verified,
                                size: 13,
                                color: context.colors.gold500,
                              ),
                            ),
                            SizedBox(width: 4.0.wMin),
                            Expanded(
                              child: Text(
                                context.l10n.account_verified,
                                style: AccountStyles.text(
                                  context,
                                  AppTypography.accountBadge,
                                  color: context.colors.accentText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 12.0.wMin),
                AccountStyles.icon(
                  context,
                  Assets.icons.svg.account.profileArrow,
                  size: 16,
                  directional: true,
                  color: context.colors.accountSupportingText,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
