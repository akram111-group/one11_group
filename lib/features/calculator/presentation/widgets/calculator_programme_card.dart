import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/based_custom_network_image_widget.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/assets_generated/assets.gen.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/calculator_programme.dart';
import 'calculator_styles.dart';

class CalculatorProgrammeCard extends StatelessWidget {
  const CalculatorProgrammeCard({
    required this.programme,
    required this.selected,
    required this.onSelected,
    super.key,
  });
  final CalculatorProgramme programme;
  final bool selected;
  final VoidCallback? onSelected;
  @override
  Widget build(BuildContext context) {
    final title = CalculatorStyles.name(context, programme),
        category = CalculatorStyles.category(context, programme),
        price = CalculatorStyles.price(context, programme);
    final image = programme.image;
    Widget fallback(BuildContext context) => Container(
      height: 125.0.hMax,
      color: context.colors.accountCardSurface,
      alignment: Alignment.center,
      child: Icon(Icons.image_outlined, color: CalculatorStyles.muted(context)),
    );
    return Semantics(
      button: true,
      enabled: onSelected != null,
      onTap: onSelected,
      selected: selected,
      label: '$title, $category, $price',
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.media.r),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: context.colors.blackAlpha6,
                      offset: Offset(0, -1.0.hMax),
                      blurRadius: 4.0.r,
                      spreadRadius: 2.5.wMin,
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: selected
                ? context.colors.surface
                : context.colors.accountCardSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.media.r),
              side: BorderSide(
                color: selected
                    ? context.colors.gold500
                    : context.colors.blackAlpha0,
                width: 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: ValueKey('calculator-programme-${programme.id}'),
              onTap: onSelected,
              child: Stack(
                fit: StackFit.passthrough,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (image.toString().isEmpty)
                        SizedBox(
                          height: 125.0.hMax,
                          child: const Icon(Icons.image_outlined),
                        )
                      else
                        Opacity(
                          opacity: selected ? 1 : 0.75,
                          child: image.scheme == 'asset'
                              ? Image.asset(
                                  image.path,
                                  height: 125.0.hMax,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, _, _) =>
                                      fallback(context),
                                )
                              : BaseNetworkImage(
                                  url: image.toString(),
                                  thumbnail: true,
                                  height: 125.0.hMax,
                                  fit: BoxFit.contain,
                                  errorBuilder: fallback,
                                ),
                        ),
                      Flexible(
                        fit: FlexFit.loose,
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 12.0.wMin,
                            vertical: 12.0.hMax,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                title,
                                style: CalculatorStyles.text(
                                  context,
                                  AppTypography.calculatorProgrammeTitle,
                                ),
                              ),
                              SizedBox(height: 2.0.hMax),
                              Padding(
                                padding: EdgeInsetsDirectional.only(
                                  end: 4.0.wMin,
                                ),
                                child: Text(
                                  category,
                                  style: CalculatorStyles.text(
                                    context,
                                    AppTypography
                                        .calculatorProgrammeDescription,
                                    color: CalculatorStyles.muted(context),
                                  ),
                                ),
                              ),
                              if (price.isNotEmpty) SizedBox(height: 6.0.hMax),
                              if (price.isNotEmpty)
                                Text(
                                  price,
                                  style: CalculatorStyles.text(
                                    context,
                                    AppTypography.calculatorProgrammePrice,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  PositionedDirectional(
                    top: 10.0.hMax,
                    end: 10.0.wMin,
                    child: Container(
                      width: 28.0.wMin,
                      height: 28.0.wMin,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? context.colors.gold500
                            : context.colors.blackAlpha25,
                        border: selected
                            ? null
                            : Border.all(color: context.colors.white, width: 2),
                      ),
                      child: selected
                          ? CalculatorStyles.icon(
                              context,
                              Assets.icons.svg.calculator.selected,
                              size: 15,
                              color: context.colors.brown950,
                            )
                          : null,
                    ),
                  ),
                  if (selected)
                    PositionedDirectional(
                      top: 12.0.hMax,
                      start: 10.0.wMin,
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.colors.gold500,
                          borderRadius: BorderRadius.circular(AppRadius.pill.r),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 8.0.wMin,
                          vertical: 2.0.hMax,
                        ),
                        child: Text(
                          context.l10n.calculator_selected.toUpperCase(),
                          style: CalculatorStyles.text(
                            context,
                            AppTypography.calculatorSelected,
                            color: context.colors.brown950,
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
