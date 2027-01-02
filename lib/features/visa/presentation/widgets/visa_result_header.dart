import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/visa_selection.dart';
import 'visa_styles.dart';

class VisaResultHeader extends StatelessWidget {
  const VisaResultHeader({
    required this.onBack,
    required this.onShare,
    super.key,
  });
  final VoidCallback onBack;
  final ValueChanged<BuildContext>? onShare;
  @override
  Widget build(BuildContext context) {
    final shadow = [
      BoxShadow(
        color: context.colors.ink900.withValues(alpha: .04),
        offset: Offset(0, 1.0.hMax),
        blurRadius: 1.0.r,
      ),
      BoxShadow(
        color: context.colors.ink900.withValues(alpha: .18),
        offset: Offset(0, 10.0.hMax),
        blurRadius: 14.0.r,
      ),
    ];
    BoxDecoration decoration({bool circle = false}) => BoxDecoration(
      color: context.colors.surface,
      shape: circle ? BoxShape.circle : BoxShape.rectangle,
      borderRadius: circle ? null : BorderRadius.circular(999.0.r),
      border: Border.all(
        color: context.colors.onSurface.withValues(alpha: .07),
      ),
      boxShadow: shadow,
    );
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.0.wMin),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            key: const ValueKey('visa-result-back'),
            tooltip: context.l10n.visa_back,
            onPressed: onBack,
            padding: EdgeInsets.all(4.0.wMin),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            icon: Container(
              width: 40.0.wMin,
              height: 40.0.wMin,
              decoration: decoration(circle: true),
              child: Center(
                child: VisaStyles.icon(
                  context,
                  Assets.icons.svg.accountDetails.back,
                  size: 20,
                  color: context.colors.onSurface,
                  directional: true,
                ),
              ),
            ),
          ),
          Flexible(
            child: Builder(
              builder: (anchor) => Semantics(
                button: true,
                enabled: onShare != null,
                excludeSemantics: true,
                label: context.l10n.visa_share,
                onTap: onShare == null ? null : () => onShare!(anchor),
                child: InkWell(
                  key: const ValueKey('visa-share'),
                  onTap: onShare == null ? null : () => onShare!(anchor),
                  borderRadius: BorderRadius.circular(999.0.r),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.0.wMin),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Container(
                          decoration: decoration(),
                          padding: EdgeInsets.symmetric(
                            horizontal: 14.0.wMin,
                            vertical: 8.0.hMax,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              VisaStyles.icon(
                                context,
                                Assets.icons.svg.visa.share,
                                size: 14,
                                color: context.colors.onSurface,
                              ),
                              SizedBox(width: 6.0.wMin),
                              Flexible(
                                child: Text(
                                  context.l10n.visa_share,
                                  style: VisaStyles.text(
                                    context,
                                    AppTypography.visaShare,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VisaRouteSummary extends StatelessWidget {
  const VisaRouteSummary({
    required this.request,
    this.centered = false,
    super.key,
  });
  final VisaCheckRequest request;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final color = centered
        ? context.colors.secondaryText
        : VisaStyles.resultMuted(context);
    final style = VisaStyles.text(
      context,
      AppTypography.visaRouteLabel,
      color: color,
    );
    Widget country(VisaCountry country) => Text(
      '${country.flag} ${country.label(rtl)}',
      style: style,
      textAlign: centered ? TextAlign.center : TextAlign.start,
    );
    return Semantics(
      excludeSemantics: true,
      label: context.l10n.visa_route_summary(
        request.passport.label(rtl),
        request.destination.label(rtl),
      ),
      child: Wrap(
        alignment: centered ? WrapAlignment.center : WrapAlignment.start,
        spacing: 8.0.wMin,
        runSpacing: 4.0.hMax,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          country(request.passport),
          VisaStyles.icon(
            context,
            Assets.icons.svg.visa.flight,
            color: color,
            size: 13,
            directional: true,
          ),
          country(request.destination),
        ],
      ),
    );
  }
}
