import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'calculator_styles.dart';

class CalculatorResultScaffold extends StatelessWidget {
  const CalculatorResultScaffold({
    required this.body,
    required this.onBack,
    required this.onClose,
    required this.onRestart,
    required this.onConsultation,
    this.shareButton,
    super.key,
  });
  final Widget body;
  final Widget? shareButton;
  final VoidCallback onBack, onClose, onRestart;
  final VoidCallback? onConsultation;
  @override
  Widget build(BuildContext context) {
    Widget action(
      String key,
      String label,
      SvgGenImage icon,
      VoidCallback onTap, {
      bool directional = false,
      double size = 18,
    }) => IconButton(
      key: ValueKey(key),
      tooltip: label,
      onPressed: onTap,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      icon: Container(
        width: 36.0.wMin,
        height: 36.0.wMin,
        decoration: BoxDecoration(
          color: context.colors.accountCardSurface,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: CalculatorStyles.icon(
            context,
            icon,
            size: size,
            directional: directional,
          ),
        ),
      ),
    );
    final light = context.theme.brightness == Brightness.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (light ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light)
          .copyWith(
            statusBarColor: context.colors.blackAlpha0,
            systemNavigationBarColor: context.colors.surface,
            systemNavigationBarIconBrightness: light
                ? Brightness.dark
                : Brightness.light,
            systemNavigationBarContrastEnforced: false,
          ),
      child: Scaffold(
        backgroundColor: context.colors.surface,
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: CustomScrollView(
                key: const ValueKey('calculator-result-scroll'),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: math.max(
                            0,
                            39.8.hMax - MediaQuery.viewPaddingOf(context).top,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 14.0.wMin),
                          child: Row(
                            children: [
                              action(
                                'calculator-result-back',
                                context.l10n.calculator_back,
                                Assets.icons.svg.calculator.resultBack,
                                onBack,
                                directional: true,
                              ),
                              Expanded(
                                child: Text(
                                  context.l10n.calculator_result_header,
                                  textAlign: TextAlign.center,
                                  style: CalculatorStyles.text(
                                    context,
                                    AppTypography.calculatorResultHeader,
                                    color: CalculatorStyles.muted(context),
                                  ),
                                ),
                              ),
                              action(
                                'calculator-result-close',
                                context.l10n.calculator_result_close,
                                Assets.icons.svg.calculator.resultClose,
                                onClose,
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                        if (body is! BaseErrorWidget) ...[
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              24.0.wMin,
                              24.0.hMax,
                              24.0.wMin,
                              0,
                            ),
                            child: body,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (body is BaseErrorWidget)
                    SliverFillRemaining(hasScrollBody: false, child: body)
                  else
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            24.0.wMin,
                            28.0.hMax,
                            24.0.wMin,
                            math.max(
                              0,
                              36.0.hMax -
                                  MediaQuery.viewPaddingOf(context).bottom,
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              BaseElevatedButton.primary(
                                key: const ValueKey('calculator-consultation'),
                                label:
                                    context.l10n.calculator_result_consultation,
                                onPressed: onConsultation,
                                iconSpacing: 8,
                                leading: CalculatorStyles.icon(
                                  context,
                                  Assets
                                      .icons
                                      .svg
                                      .calculator
                                      .resultConsultation,
                                  color: context.colors.brown950,
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: context.colors.gold500,
                                  foregroundColor: context.colors.brown950,
                                  minimumSize: Size.fromHeight(56.0.hMax),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 16.0.wMin,
                                    vertical: 16.0.hMax,
                                  ),
                                  elevation: 0,
                                  shape: const StadiumBorder(),
                                  textStyle: CalculatorStyles.text(
                                    context,
                                    AppTypography.button,
                                  ),
                                ),
                              ),
                              if (shareButton != null) ...[
                                SizedBox(height: 12.0.hMax),
                                shareButton!,
                              ],
                              TextButton(
                                key: const ValueKey('calculator-restart'),
                                onPressed: onRestart,
                                style: TextButton.styleFrom(
                                  foregroundColor: context.colors.secondaryText,
                                  minimumSize: Size.fromHeight(50.0.hMax),
                                  padding: EdgeInsets.symmetric(
                                    vertical: 12.0.hMax,
                                    horizontal: 8.0.wMin,
                                  ),
                                  textStyle: CalculatorStyles.text(
                                    context,
                                    AppTypography.calculatorResultHeader,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    CalculatorStyles.icon(
                                      context,
                                      Assets.icons.svg.calculator.resultRestart,
                                      size: 15,
                                      color: context.colors.secondaryText,
                                    ),
                                    SizedBox(width: 6.0.wMin),
                                    Flexible(
                                      child: Text(
                                        context.l10n.calculator_result_restart,
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
