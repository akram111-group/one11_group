import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../../../core/presentation/widgets/based_custom_network_image_widget.dart';
import '../../../../core/presentation/widgets/thumbnail_image.dart';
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

  Widget _image(BuildContext context) {
    final uri = avatar;
    final bytes = preview ?? uri?.data?.contentAsBytes();
    if (bytes != null) {
      return Image(
        image: thumbnailImage(
          context,
          MemoryImage(bytes),
          width: size.wMin,
          height: size.wMin,
          fit: BoxFit.cover,
        ),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(context),
      );
    }
    if (uri == null) return _fallback(context);
    if (uri.scheme == 'asset') {
      return Image.asset(
        uri.path,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallback(context),
      );
    }
    return BaseNetworkImage(
      url: uri.toString(),
      thumbnail: true,
      errorBuilder: _fallback,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: ClipOval(
        child: SizedBox.square(dimension: size.wMin, child: _image(context)),
      ),
    );
  }
}
