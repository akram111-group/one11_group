import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/custom_spin_kit_pulse.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'account_styles.dart';

class AccountAvatar extends StatelessWidget {
  const AccountAvatar({
    required this.name,
    this.avatar,
    this.preview,
    this.size = 56,
    super.key,
  });
  final String name;
  final Uri? avatar;
  final Uint8List? preview;
  final double size;

  Widget _fallback(BuildContext context) => ColoredBox(
    color: context.colors.homeOutline,
    child: Center(
      child: name.trim().isEmpty
          ? AccountStyles.icon(context, Assets.icons.svg.account.personal)
          : Text(
              name.trim().characters.first.toUpperCase(),
              style: AccountStyles.text(context, AppTypography.accountName),
            ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final uri = avatar;
    final ImageProvider? image = preview != null
        ? MemoryImage(preview!)
        : uri == null
        ? null
        : uri.scheme == 'asset'
        ? AssetImage(uri.path)
        : uri.scheme == 'data' && uri.data != null
        ? MemoryImage(uri.data!.contentAsBytes())
        : CachedNetworkImageProvider(uri.toString());
    return ExcludeSemantics(
      child: ClipOval(
        child: SizedBox.square(
          dimension: size.wMin,
          child: image == null
              ? _fallback(context)
              : Image(
                  image: image,
                  frameBuilder: image is CachedNetworkImageProvider
                      ? CustomSpinKitPulse.imageFrame
                      : null,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _fallback(context),
                ),
        ),
      ),
    );
  }
}
