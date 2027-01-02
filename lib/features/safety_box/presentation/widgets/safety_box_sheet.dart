import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/presentation/widgets/base_sheet/base_sheet.dart';
import '../../../../core/presentation/widgets/base_svg_icon.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';

enum SafetyBoxAction { signIn, createAccount }

/// Guest introduction. Signed-in users open the vault route directly.
class SafetyBoxSheet extends StatelessWidget {
  const SafetyBoxSheet({super.key});

  static Future<SafetyBoxAction?> show(BuildContext context) =>
      BaseSheet.show<SafetyBoxAction>(
        context,
        useRootNavigator: true,
        showDragHandle: false,
        padding: EdgeInsetsDirectional.fromSTEB(
          20.0.wMin,
          20.0.hMax,
          20.0.wMin,
          math.max(0, 32.0.hMax - MediaQuery.viewPaddingOf(context).bottom),
        ),
        builder: (_) => const SafetyBoxSheet(),
      );

  TextStyle _text(BuildContext context, TextStyle token, {Color? color}) =>
      context.textStyles
          .resolve(token, color: color ?? context.colors.onSurface)
          .copyWith(inherit: true);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final light = context.theme.brightness == Brightness.light;
    final benefits = [
      context.l10n.safety_box_benefit_storage,
      context.l10n.safety_box_benefit_sharing,
      context.l10n.safety_box_benefit_ready,
    ];
    return Column(
      key: const ValueKey('safety-box-sheet'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: ExcludeSemantics(
            child: Container(
              width: 40.0.wMin,
              height: 4.0.hMax,
              decoration: BoxDecoration(
                color: light ? colors.warmGray150 : colors.warmGray600,
                borderRadius: BorderRadius.circular(2.0.r),
              ),
            ),
          ),
        ),
        SizedBox(height: 8.0.hMax),
        Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  context.l10n.safety_box_title,
                  style: _text(context, AppTypography.safetyBoxTitle),
                ),
              ),
            ),
            SizedBox(width: 8.0.wMin),
            IconButton(
              key: const ValueKey('safety-box-close'),
              tooltip: context.l10n.safety_box_close,
              onPressed: () => Navigator.of(context).pop(),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.all(8.0.wMin),
              icon: Container(
                width: 32.0.wMin,
                height: 32.0.wMin,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: light ? colors.gray100 : colors.surfaceContainer,
                  shape: BoxShape.circle,
                ),
                child: BaseSvgIcon(
                  asset: Assets.icons.svg.safetyBox.close,
                  sourceSize: const Size.square(14.9358),
                  size: 16,
                  color: colors.onSurface,
                ),
              ),
            ),
          ],
        ),
        Text(
          context.l10n.safety_box_description,
          style: _text(
            context,
            AppTypography.safetyBoxDescription,
            color: colors.homeSupportingText,
          ),
        ),
        SizedBox(height: 12.0.hMax),
        for (var i = 0; i < benefits.length; i++) ...[
          if (i > 0) SizedBox(height: 6.0.hMax),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.textScalerOf(context).scale(6.0.hMax),
                ),
                child: ExcludeSemantics(
                  child: Container(
                    width: 6.0.wMin,
                    height: 6.0.wMin,
                    decoration: BoxDecoration(
                      color: colors.gold500,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 8.0.wMin),
              Expanded(
                child: Text(
                  benefits[i],
                  style: _text(
                    context,
                    AppTypography.caption,
                    color: colors.homeSupportingText,
                  ),
                ),
              ),
            ],
          ),
        ],
        SizedBox(height: 20.0.hMax),
        BaseElevatedButton.primary(
          key: const ValueKey('safety-box-sign-in'),
          label: context.l10n.safety_box_sign_in,
          onPressed: () => Navigator.of(context).pop(SafetyBoxAction.signIn),
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.gold500,
            foregroundColor: colors.brown950,
            elevation: 0,
            minimumSize: Size.fromHeight(48.0.hMax),
            padding: EdgeInsets.symmetric(
              horizontal: 16.0.wMin,
              vertical: 12.0.hMax,
            ),
            shape: const StadiumBorder(),
            textStyle: _text(context, AppTypography.safetyBoxPrimaryAction),
          ),
        ),
        SizedBox(height: 8.0.hMax),
        TextButton(
          key: const ValueKey('safety-box-create-account'),
          onPressed: () =>
              Navigator.of(context).pop(SafetyBoxAction.createAccount),
          style: TextButton.styleFrom(
            foregroundColor: colors.homeSupportingText,
            minimumSize: Size.fromHeight(48.0.hMax),
            padding: EdgeInsets.symmetric(
              horizontal: 12.0.wMin,
              vertical: 10.0.hMax,
            ),
            textStyle: _text(context, AppTypography.safetyBoxSecondaryAction),
          ),
          child: Text(context.l10n.safety_box_create_account),
        ),
      ],
    );
  }
}
