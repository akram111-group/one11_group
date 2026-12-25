import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/custom_spin_kit_pulse.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/service_catalogue.dart';
import 'services_styles.dart';

class ServiceCatalogueGrid extends StatelessWidget {
  const ServiceCatalogueGrid({
    required this.services,
    required this.featured,
    required this.onSelected,
    super.key,
  });
  final List<CatalogueService> services;
  final bool featured;
  final ValueChanged<CatalogueService> onSelected;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final scaler = MediaQuery.textScalerOf(context);
      final smallStyle = ServicesStyles.text(
        context,
        AppTypography.servicesTile,
      );
      final largeStyle = ServicesStyles.text(
        context,
        AppTypography.servicesFeaturedTile,
      );
      final standard =
          bounds.maxWidth >= 300 &&
          scaler.scale(
                featured ? largeStyle.fontSize! : smallStyle.fontSize!,
              ) <=
              (featured ? 20 : 14);
      var columns = featured
          ? (standard ? 2 : 1)
          : (standard ? 4 : (scaler.scale(largeStyle.fontSize!) > 22 ? 1 : 2));
      final style = featured || !standard ? largeStyle : smallStyle;
      final gap = 10.0.wMin;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final inset = (featured ? 14.0 : 8.0).wMin;
      if (standard &&
          !featured &&
          scaler.scale(style.fontSize!) > style.fontSize! * 1.01) {
        columns = math.min(columns, 3);
        var minimumLabelWidth = 0.0;
        for (final service in services) {
          final painter = TextPainter(
            text: TextSpan(text: service.label(rtl), style: style),
            textScaler: scaler,
            textDirection: Directionality.of(context),
          )..layout();
          minimumLabelWidth = math.max(
            minimumLabelWidth,
            painter.minIntrinsicWidth,
          );
          painter.dispose();
        }
        while (columns > 1 &&
            (bounds.maxWidth - gap * (columns - 1)) / columns - inset * 2 <
                minimumLabelWidth) {
          columns--;
        }
      }
      final width = (bounds.maxWidth - gap * (columns - 1)) / columns;
      final horizontal =
          !standard &&
          bounds.maxWidth >= 300 &&
          MediaQuery.sizeOf(context).height < 400;
      final labelWidth =
          width -
          inset * 2 -
          (horizontal ? (featured ? 78.0 : 58.0).wMin + 12.0.wMin : 0);
      double height(CatalogueService service) {
        final painter = TextPainter(
          text: TextSpan(text: service.label(rtl), style: style),
          textScaler: scaler,
          textDirection: Directionality.of(context),
        )..layout(maxWidth: math.max(1, labelWidth));
        final labelHeight = painter.height;
        painter.dispose();
        final minHeight = (featured ? 108.0 : 104.0).hMax;
        if (horizontal) {
          return math.max(
            minHeight,
            math.max(labelHeight, (featured ? 72.0 : 54.0).wMin) + 20.0.hMax,
          );
        }
        final clearHeight =
            (featured ? 4.0 : 2.0).hMax +
            (featured ? 72.0 : 54.0).wMin +
            8.0.hMax +
            labelHeight +
            10.0.hMax;
        return math.max(minHeight, clearHeight);
      }

      return Column(
        children: [
          for (var start = 0; start < services.length; start += columns) ...[
            if (start > 0) SizedBox(height: 10.0.hMax),
            Builder(
              builder: (context) {
                final row = services
                    .skip(start)
                    .take(columns)
                    .toList(growable: false);
                final rowHeight = row.map(height).reduce(math.max);
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) SizedBox(width: gap),
                      SizedBox(
                        width: width,
                        height: rowHeight,
                        child: column >= row.length
                            ? null
                            : ServiceCatalogueTile(
                                service: row[column],
                                featured: featured,
                                horizontal: horizontal,
                                style: style,
                                onSelected: () => onSelected(row[column]),
                              ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ],
      );
    },
  );
}

class ServiceCatalogueTile extends StatelessWidget {
  const ServiceCatalogueTile({
    required this.service,
    required this.featured,
    required this.style,
    required this.onSelected,
    this.horizontal = false,
    super.key,
  });
  final CatalogueService service;
  final bool featured, horizontal;
  final TextStyle style;
  final VoidCallback onSelected;
  @override
  Widget build(BuildContext context) {
    final title = service.label(
      Directionality.of(context) == TextDirection.rtl,
    );
    final image = service.image;
    final width = (featured ? 78.0 : 58.0).wMin;
    final height = (featured ? 72.0 : 54.0).wMin;
    Widget fallback() => SizedBox(
      width: width,
      height: height,
      child: Icon(Icons.image_outlined, color: context.colors.gray700),
    );
    final imageWidget = image == null
        ? fallback()
        : Image(
            image: image.scheme == 'asset'
                ? AssetImage(image.path)
                : CachedNetworkImageProvider(image.toString()),
            frameBuilder: image.scheme == 'asset'
                ? null
                : CustomSpinKitPulse.imageFrame,
            width: width,
            height: height,
            fit: image.scheme == 'asset' ? BoxFit.cover : BoxFit.contain,
            filterQuality: FilterQuality.high,
            excludeFromSemantics: true,
            errorBuilder: (_, error, stack) => fallback(),
          );
    final artwork = context.theme.brightness == Brightness.dark
        ? DecoratedBox(
            key: ValueKey('catalogue-artwork-${service.id}'),
            decoration: BoxDecoration(
              color: context.colors.gray100,
              borderRadius: BorderRadius.circular(12.0.r),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12.0.r),
              child: imageWidget,
            ),
          )
        : imageWidget;
    return Semantics(
      button: true,
      label: title,
      onTap: onSelected,
      excludeSemantics: true,
      child: Material(
        color: context.colors.accountCardSurface,
        borderRadius: BorderRadius.circular(16.0.r),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('catalogue-service-${service.id}'),
          onTap: onSelected,
          borderRadius: BorderRadius.circular(16.0.r),
          child: horizontal
              ? Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: (featured ? 14.0 : 8.0).wMin,
                    vertical: 10.0.hMax,
                  ),
                  child: Row(
                    children: [
                      artwork,
                      SizedBox(width: 12.0.wMin),
                      Expanded(child: Text(title, style: style)),
                    ],
                  ),
                )
              : Stack(
                  children: [
                    if (featured)
                      PositionedDirectional(
                        top: 4.0.hMax,
                        end: 7.5.wMin,
                        child: artwork,
                      )
                    else
                      PositionedDirectional(
                        top: 2.0.hMax,
                        start: 0,
                        end: 0,
                        child: Center(child: artwork),
                      ),
                    PositionedDirectional(
                      start: (featured ? 14.0 : 8.0).wMin,
                      end: (featured ? 14.0 : 8.0).wMin,
                      bottom: 10.0.hMax,
                      child: Text(title, style: style),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
