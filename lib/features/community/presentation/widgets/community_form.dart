import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/presentation/widgets/fields/base_reactive_text_field.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../../domain/entities/community_setup.dart';
import '../ui-models/community_input.dart';
import 'community_styles.dart';
import 'community_selector.dart';
import 'community_profile_card.dart';

class CommunityForm extends StatelessWidget {
  const CommunityForm({
    required this.form,
    required this.setup,
    required this.onJoin,
    required this.onPhoto,
    this.photo,
    this.error,
    this.busy = false,
    this.picking = false,
    this.onNationalityChanged,
    super.key,
  });
  final CommunityInputForm form;
  final CommunitySetup setup;
  final ProfilePhotoUpload? photo;
  final VoidCallback onJoin, onPhoto;
  final String? error;
  final bool busy, picking;
  final ValueChanged<String>? onNationalityChanged;
  @override
  Widget build(BuildContext context) {
    final a = Assets.icons.svg.community;
    final later = BaseElevatedButton.outline(
      key: const ValueKey('community-later'),
      label: context.l10n.community_later,
      onPressed: () => Navigator.of(context).pop(false),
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
        textStyle: CommunityStyles.text(
          context,
          AppTypography.communitySecondaryAction,
        ),
      ),
    );
    final join = BaseElevatedButton.primary(
      key: const ValueKey('community-join'),
      label: context.l10n.community_join,
      loading: busy,
      onPressed: picking ? null : onJoin,
      leading: CommunityStyles.icon(
        context,
        a.join,
        size: 18,
        color: context.colors.brown950,
      ),
      iconSpacing: 6,
      style: ElevatedButton.styleFrom(
        backgroundColor: context.colors.gold500,
        foregroundColor: context.colors.brown950,
        elevation: 0,
        minimumSize: Size.fromHeight(52.0.hMax),
        padding: EdgeInsets.symmetric(
          horizontal: 18.0.wMin,
          vertical: 14.0.hMax,
        ),
        shape: const StadiumBorder(),
        textStyle: CommunityStyles.text(
          context,
          AppTypography.communityPrimaryAction,
        ),
      ),
    );
    return AbsorbPointer(
      absorbing: busy,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CommunityProfileCard(
            setup: setup,
            photo: photo,
            onPhoto: busy ? null : onPhoto,
            picking: picking,
          ),
          SizedBox(height: 12.0.hMax),
          CommunitySelector(
            key: const ValueKey('community-nationality'),
            control: form.nationalityIdControl,
            label: context.l10n.community_nationality,
            choices: setup.nationalities,
            onSelected: onNationalityChanged,
            icon: a.nationality,
            chevron: a.nationalityChevron,
          ),
          SizedBox(height: 8.0.hMax),
          CommunitySelector(
            key: const ValueKey('community-location'),
            control: form.communityIdControl,
            label: context.l10n.community_location,
            choices: setup.communities,
            icon: a.community,
            chevron: a.communityChevron,
          ),
          SizedBox(height: 8.0.hMax),
          BaseReactiveTextField(
            key: const ValueKey('community-occupation'),
            control: form.occupationControl,
            label: context.l10n.community_occupation,
            decoration: CommunityStyles.occupation(context),
            textStyle: CommunityStyles.text(context, AppTypography.input),
            textInputAction: TextInputAction.done,
            onSubmitted: onJoin,
            autofillHints: const [AutofillHints.jobTitle],
          ),
          if (error != null)
            Padding(
              padding: EdgeInsets.only(top: 12.0.hMax),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error!,
                  style: CommunityStyles.text(
                    context,
                    AppTypography.caption,
                    color: context.colors.error,
                  ),
                ),
              ),
            ),
          SizedBox(height: 20.0.hMax),
          LayoutBuilder(
            builder: (context, bounds) =>
                bounds.maxWidth < 280 ||
                    MediaQuery.textScalerOf(context).scale(15) > 22.5
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      join,
                      SizedBox(height: 8.0.hMax),
                      later,
                    ],
                  )
                : Row(
                    children: [
                      Expanded(flex: 188, child: later),
                      SizedBox(width: 8.0.wMin),
                      Expanded(flex: 149, child: join),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
