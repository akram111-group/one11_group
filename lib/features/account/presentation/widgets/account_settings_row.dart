import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../account_destination.dart';
import 'account_styles.dart';

class AccountSettingsRow extends StatelessWidget {
  const AccountSettingsRow({
    required this.destination,
    required this.label,
    required this.icon,
    required this.onTap,
    this.arrow,
    this.detail,
    this.toggleValue,
    this.busy = false,
    super.key,
  });
  final AccountDestination destination;
  final String label;
  final SvgGenImage icon;
  final VoidCallback onTap;
  final SvgGenImage? arrow;
  final String? detail;
  final bool? toggleValue;
  final bool busy;

  @override
  Widget build(BuildContext context) => Semantics(
    key: ValueKey('account-row-${destination.name}'),
    label: detail == null ? label : '$label, $detail',
    button: toggleValue == null,
    toggled: toggleValue,
    enabled: !busy,
    excludeSemantics: true,
    child: InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(AppRadius.r12.r),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 14.0.hMax),
          child: Row(
            children: [
              AccountStyles.icon(context, icon),
              SizedBox(width: 14.0.wMin),
              Expanded(
                child: _Label(label: label, detail: detail),
              ),
              if (busy) ...[
                SizedBox(width: 14.0.wMin),
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ] else if (toggleValue != null) ...[
                SizedBox(width: 14.0.wMin),
                AccountToggle(value: toggleValue!),
              ] else if (arrow != null) ...[
                SizedBox(width: 14.0.wMin),
                AccountStyles.icon(
                  context,
                  arrow!,
                  size: 16,
                  directional: true,
                  color: context.colors.accountSupportingText,
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label({required this.label, this.detail});
  final String label;
  final String? detail;
  @override
  Widget build(BuildContext context) {
    final style = AccountStyles.text(context, AppTypography.accountRow);
    final secondary = AccountStyles.text(
      context,
      AppTypography.accountDetail,
      color: context.colors.accountSupportingText,
    );
    if (detail == null) return Text(label, style: style);
    return LayoutBuilder(
      builder: (context, bounds) {
        double measure(String text, TextStyle font) {
          final painter = TextPainter(
            text: TextSpan(text: text, style: font),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          final width = painter.width;
          painter.dispose();
          return width;
        }

        if (measure(label, style) + measure(detail!, secondary) + 8.0.wMin <=
            bounds.maxWidth) {
          return Row(
            children: [
              Expanded(child: Text(label, style: style)),
              SizedBox(width: 8.0.wMin),
              Text(detail!, style: secondary),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: style),
            SizedBox(height: 2.0.hMax),
            Text(detail!, style: secondary),
          ],
        );
      },
    );
  }
}

/// Visual switch; the entire accessible settings row is its 48-unit tap target.
class AccountToggle extends StatelessWidget {
  const AccountToggle({required this.value, super.key});
  final bool value;
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 160),
    width: 48.0.wMin,
    height: 28.0.wMin,
    padding: EdgeInsets.all(4.0.wMin),
    alignment: value
        ? AlignmentDirectional.centerEnd
        : AlignmentDirectional.centerStart,
    decoration: BoxDecoration(
      color: value ? context.colors.gold500 : context.colors.accountToggleTrack,
      borderRadius: BorderRadius.circular(AppRadius.pill.r),
    ),
    child: Container(
      width: 20.0.wMin,
      height: 20.0.wMin,
      decoration: BoxDecoration(
        color: context.colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: context.colors.blackAlpha10,
            offset: Offset(0, 1.0.hMax),
            blurRadius: 3.0.r,
          ),
        ],
      ),
    ),
  );
}

class AccountSection extends StatelessWidget {
  const AccountSection({required this.children, this.title, super.key});
  final String? title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (title != null) ...[
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 4.0.wMin),
          child: Semantics(
            header: true,
            child: Text(
              title!,
              style: AccountStyles.text(
                context,
                AppTypography.accountSection,
                color: context.colors.accountSupportingText,
              ),
            ),
          ),
        ),
        SizedBox(height: 8.0.hMax),
      ],
      Material(
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(AppRadius.card.r),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0.wMin),
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: context.theme.brightness == Brightness.light
                        ? context.colors.ink900Alpha12
                        : context.colors.homeOutline,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ),
    ],
  );
}
