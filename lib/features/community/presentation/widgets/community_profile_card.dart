import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../../../account/presentation/widgets/account_avatar.dart';
import '../../domain/entities/community_setup.dart';
import 'community_styles.dart';

class CommunityProfileCard extends StatelessWidget {
  const CommunityProfileCard({
    required this.setup,
    required this.onPhoto,
    this.photo,
    this.picking = false,
    super.key,
  });
  final CommunitySetup setup;
  final ProfilePhotoUpload? photo;
  final VoidCallback? onPhoto;
  final bool picking;
  @override
  Widget build(BuildContext context) {
    final identity = Row(
      children: [
        AccountAvatar(
          name: setup.name,
          avatar: setup.avatar,
          preview: photo?.bytes,
          size: 48,
        ),
        SizedBox(width: 14.0.wMin),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                setup.name,
                style: CommunityStyles.text(
                  context,
                  AppTypography.communityName,
                ),
              ),
              if (setup.mobile.trim().isNotEmpty)
                Text(
                  setup.mobile,
                  textDirection: TextDirection.ltr,
                  style: CommunityStyles.text(
                    context,
                    AppTypography.caption,
                    color: CommunityStyles.supportingColor(context),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
    final change = TextButton(
      key: const ValueKey('community-change-photo'),
      onPressed: picking ? null : onPhoto,
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: EdgeInsets.zero,
        textStyle: CommunityStyles.text(
          context,
          AppTypography.communityPhotoAction,
        ),
        foregroundColor: CommunityStyles.supportingColor(context),
      ),
      child: picking
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator.adaptive(strokeWidth: 2),
            )
          : Text(context.l10n.community_change_photo),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(AppRadius.field.r),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 12.0.wMin,
          vertical: 12.0.hMax,
        ),
        child: LayoutBuilder(
          builder: (context, bounds) =>
              bounds.maxWidth < 300 ||
                  MediaQuery.textScalerOf(context).scale(16) > 20
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    identity,
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: change,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: identity),
                    SizedBox(width: 8.0.wMin),
                    change,
                  ],
                ),
        ),
      ),
    );
  }
}
