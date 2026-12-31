import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/support_ticket.dart';

abstract final class SupportStyles {
  static Color get replyGold => const Color(0xFF967600);
  static Color get closedBackground => const Color(0xFFE0E0E5);
  static Color messageBackground(BuildContext context) =>
      context.theme.brightness == Brightness.light
      ? const Color(0xFFFCF3C4)
      : context.colors.gold900;

  static Color muted(BuildContext context) =>
      context.theme.brightness == Brightness.light &&
          !MediaQuery.highContrastOf(context)
      ? context.colors.gray500
      : context.colors.accountSupportingText;

  static String date(
    BuildContext context,
    DateTime value, {
    bool includeTime = false,
  }) {
    final local = value.toLocal();
    final locale = Localizations.localeOf(context).toString();
    final today = DateUtils.isSameDay(local, DateTime.now());
    final day = today
        ? context.l10n.support_today
        : DateFormat('d MMM yyyy', locale).format(local);
    return today || includeTime
        ? '$day, ${DateFormat.Hm(locale).format(local)}'
        : day;
  }

  static TextStyle text(
    BuildContext context,
    TextStyle token, {
    Color? color,
  }) => context.textStyles
      .resolve(token, color: color ?? context.colors.onSurface)
      .copyWith(inherit: true);
  static Widget icon(
    BuildContext context,
    SvgGenImage asset, {
    double size = 20,
    Color? color,
    bool directional = false,
  }) => BaseSvgIcon(
    asset: asset,
    sourceSize: _sizes[asset.path]!,
    size: size,
    color: color ?? context.colors.onSurface,
    mirrorInRtl: directional,
  );
  static String topic(BuildContext context, SupportTopic topic) =>
      switch (topic) {
        SupportTopic.technicalIssue => context.l10n.support_technical,
        SupportTopic.application => context.l10n.support_application,
        SupportTopic.payments => context.l10n.support_payments,
        SupportTopic.account => context.l10n.support_account,
        SupportTopic.other => context.l10n.support_other,
      };
  static Widget heading(BuildContext context, String label) => Semantics(
    header: true,
    child: Text(label, style: text(context, AppTypography.supportSection)),
  );
  static InputDecoration message(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.search.r),
      borderSide: BorderSide(color: context.colors.blackAlpha0, width: 1.5),
    );
    return InputDecoration(
      hintText: context.l10n.support_message_hint,
      hintStyle: text(
        context,
        AppTypography.supportMessage,
        color: muted(context),
      ),
      filled: true,
      fillColor: context.colors.accountCardSurface,
      constraints: BoxConstraints(minHeight: 113.0.hMax),
      contentPadding: EdgeInsets.symmetric(
        horizontal: 16.0.wMin,
        vertical: 12.0.hMax,
      ),
      border: border,
      enabledBorder: border,
      disabledBorder: border,
      errorMaxLines: 3,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: context.colors.gold500, width: 1.5),
      ),
      errorBorder: border.copyWith(
        borderSide: BorderSide(color: context.colors.error, width: 1.5),
      ),
      focusedErrorBorder: border.copyWith(
        borderSide: BorderSide(color: context.colors.error, width: 1.5),
      ),
    );
  }

  static final _sizes = {
    Assets.icons.svg.safetyBox.download.path: const Size.square(20),
    Assets.icons.svg.support.ticketImage.path: const Size.square(18),
    Assets.icons.svg.support.newReply.path: const Size.square(7),
    Assets.icons.svg.support.replyAttachment.path: const Size.square(19),
    Assets.icons.svg.support.ticketBack.path: const Size.square(20),
    Assets.icons.svg.support.staff.path: const Size.square(14),
    Assets.icons.svg.support.call.path: const Size.square(22.4037),
    Assets.icons.svg.support.whatsapp.path: const Size.square(22.4037),
    Assets.icons.svg.support.email.path: const Size.square(22.4037),
    Assets.icons.svg.support.callChevron.path: const Size.square(14.9358),
    Assets.icons.svg.support.whatsappChevron.path: const Size.square(14.9358),
    Assets.icons.svg.support.emailChevron.path: const Size.square(14.9358),
    Assets.icons.svg.support.attachment.path: const Size.square(14.9358),
    Assets.icons.svg.support.ticket.path: const Size.square(18.6697),
    Assets.icons.svg.support.location.path: const Size.square(20.5367),
    Assets.icons.svg.support.clock.path: const Size.square(13.0688),
    Assets.icons.svg.support.directions.path: const Size.square(15.8693),
    Assets.icons.svg.support.facebook.path: const Size.square(18.6697),
    Assets.icons.svg.support.instagram.path: const Size.square(18.6697),
    Assets.icons.svg.support.tiktok.path: const Size.square(18.6697),
    Assets.icons.svg.support.x.path: const Size.square(18.6697),
    Assets.icons.svg.support.socialWhatsapp.path: const Size.square(18.6697),
    Assets.icons.svg.support.telegram.path: const Size.square(18.6697),
    Assets.icons.svg.support.youtube.path: const Size.square(18.6697),
  };
}
