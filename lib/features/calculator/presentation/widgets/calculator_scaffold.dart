import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/base_error_widget.dart';
import '../../../../core/presentation/widgets/buttons/base_elevated_button.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import 'calculator_styles.dart';

class CalculatorScaffold extends StatelessWidget {
  const CalculatorScaffold({
    required this.body,
    required this.onBack,
    required this.onContinue,
    this.step = 1,
    this.title,
    this.description,
    this.continueLabel,
    this.continueIcon,
    super.key,
  });
  final int step;
  final String? title, description, continueLabel;
  final SvgGenImage? continueIcon;
  final Widget body;
  final VoidCallback onBack;
  final VoidCallback? onContinue;
  @override
  Widget build(BuildContext context) {
    final light = context.theme.brightness == Brightness.light;
    final overlay = light
        ? SystemUiOverlayStyle.dark
        : SystemUiOverlayStyle.light;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay.copyWith(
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
                key: const ValueKey('calculator-scroll'),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: math.max(
                            0,
                            35.5.hMax - MediaQuery.viewPaddingOf(context).top,
                          ),
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 20.0.wMin),
                          child: Row(
                            children: [
                              IconButton(
                                key: const ValueKey('calculator-back'),
                                tooltip: context.l10n.calculator_back,
                                onPressed: onBack,
                                padding: EdgeInsets.all(4.0.wMin),
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                icon: Container(
                                  width: 40.0.wMin,
                                  height: 40.0.wMin,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: context.colors.accountCardSurface,
                                  ),
                                  child: CalculatorStyles.icon(
                                    context,
                                    Assets.icons.svg.accountDetails.back,
                                    directional: true,
                                  ),
                                ),
                              ),
                              SizedBox(width: 8.0.wMin),
                              Expanded(
                                child: ExcludeSemantics(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.pill.r,
                                    ),
                                    child: LinearProgressIndicator(
                                      value: step / 3,
                                      minHeight: 6.0.hMax,
                                      color: context.colors.gold500,
                                      backgroundColor:
                                          context.colors.accountCardSurface,
                                    ),
                                  ),
                                ),
                              ),
                              SizedBox(width: 16.0.wMin),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14.0.wMin,
                                  vertical: 6.0.hMax,
                                ),
                                decoration: BoxDecoration(
                                  color: context.colors.accountCardSurface,
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill.r,
                                  ),
                                ),
                                child: Text(
                                  context.l10n.calculator_progress(step),
                                  style: CalculatorStyles.text(
                                    context,
                                    AppTypography.calculatorProgrammePrice,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: EdgeInsetsDirectional.fromSTEB(
                            24.0.wMin,
                            32.0.hMax,
                            24.0.wMin,
                            0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  title ?? context.l10n.calculator_question,
                                  style: CalculatorStyles.text(
                                    context,
                                    AppTypography.accountDetailsTitle,
                                  ),
                                ),
                              ),
                              SizedBox(height: 8.0.hMax),
                              Text(
                                description ??
                                    context.l10n.calculator_description,
                                style: CalculatorStyles.text(
                                  context,
                                  AppTypography.accountDetailsDescription,
                                  color: context.colors.secondaryText,
                                ),
                              ),
                              if (body is! BaseErrorWidget) ...[
                                SizedBox(
                                  height: step == 1 ? 16.0.hMax : 28.0.hMax,
                                ),
                                body,
                              ],
                            ],
                          ),
                        ),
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
                          padding: EdgeInsetsDirectional.fromSTEB(
                            24.0.wMin,
                            24.0.hMax,
                            24.0.wMin,
                            math.max(
                              0,
                              36.0.hMax -
                                  MediaQuery.viewPaddingOf(context).bottom,
                            ),
                          ),
                          child: SizedBox(
                            width: double.infinity,
                            child: BaseElevatedButton.primary(
                              key: const ValueKey('calculator-continue'),
                              label:
                                  continueLabel ??
                                  context.l10n.calculator_continue,
                              onPressed: onContinue,
                              trailing: CalculatorStyles.icon(
                                context,
                                continueIcon ??
                                    Assets.icons.svg.calculator.continueArrow,
                                size: 16,
                                color: context.colors.brown950,
                                directional: true,
                              ),
                              iconSpacing: 8,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: context.colors.gold500,
                                foregroundColor: context.colors.brown950,
                                elevation: 0,
                                minimumSize: Size.fromHeight(56.0.hMax),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 20.0.wMin,
                                  vertical: 16.0.hMax,
                                ),
                                shape: const StadiumBorder(),
                                textStyle: CalculatorStyles.text(
                                  context,
                                  AppTypography.button,
                                ),
                              ),
                            ),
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
