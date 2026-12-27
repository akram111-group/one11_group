import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/presentation/widgets/based_custom_network_image_widget.dart';
import '../../../../core/presentation/widgets/image_feed.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/service_catalogue.dart';
import 'services_styles.dart';

typedef _ServiceRow = ({WidgetBuilder build, Iterable<Uri?> images});

class ServiceCatalogueGrid extends StatelessWidget {
  const ServiceCatalogueGrid({
    required this.catalogue,
    required this.availableWidth,
    required this.onSelected,
    super.key,
  });
  final ServiceCatalogue catalogue;
  final double availableWidth;
  final ValueChanged<CatalogueService> onSelected;

  @override
  Widget build(BuildContext context) {
    // One lazy list across all sections. Separate lists would each build
    // their first row eagerly to estimate the scroll extent.
    final rows = <_ServiceRow>[];
    final groups = <ServiceCategory, List<CatalogueService>>{};
    for (final service in catalogue.services) {
      (groups[service.category] ??= []).add(service);
    }
    for (final category in [...catalogue.categories, ServiceCategory.other]) {
      final items = groups.remove(category);
      if (items == null) continue;
      rows.add((
        images: const [],
        build: (context) => Padding(
          key: ValueKey('services-section-${category.id}'),
          padding: EdgeInsets.only(bottom: 12.0.hMax),
          child: Semantics(
            header: true,
            child: Text(
              ServicesStyles.section(context, category),
              style: ServicesStyles.text(
                context,
                AppTypography.servicesSection,
              ),
            ),
          ),
        ),
      ));
      final featured = items.where((item) => item.featured).toList();
      final regular = items.where((item) => !item.featured).toList();
      if (featured.isNotEmpty) {
        rows.addAll(_rows(context, featured, true));
      }
      if (regular.isNotEmpty) {
        rows.addAll(_rows(context, regular, false));
      }
      rows.add((images: const [], build: (_) => SizedBox(height: 18.0.hMax)));
    }
    return ImageFeed(
      imagesForRow: (index) => rows[index].images,
      itemCount: rows.length,
      itemBuilder: (context, index) => rows[index].build(context),
    );
  }

  Iterable<_ServiceRow> _rows(
    BuildContext context,
    List<CatalogueService> services,
    bool featured,
  ) sync* {
    final scaler = MediaQuery.textScalerOf(context);
    final smallStyle = ServicesStyles.text(context, AppTypography.servicesTile);
    final largeStyle = ServicesStyles.text(
      context,
      AppTypography.servicesFeaturedTile,
    );
    final standard =
        availableWidth >= 300 &&
        scaler.scale(featured ? largeStyle.fontSize! : smallStyle.fontSize!) <=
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
          (availableWidth - gap * (columns - 1)) / columns - inset * 2 <
              minimumLabelWidth) {
        columns--;
      }
    }
    final width = (availableWidth - gap * (columns - 1)) / columns;
    final horizontal =
        !standard &&
        availableWidth >= 300 &&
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

    for (var i = 0; i < services.length; i += columns) {
      final row = services.sublist(i, math.min(i + columns, services.length));
      yield (
        images: row.map((service) => service.image),
        build: (context) {
          final rowHeight = row.map(height).reduce(math.max);
          return Padding(
            padding: EdgeInsets.only(bottom: 10.0.hMax),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final service in row) ...[
                  if (service != row.first) SizedBox(width: gap),
                  SizedBox(
                    width: width,
                    height: rowHeight,
                    child: ServiceCatalogueTile(
                      service: service,
                      featured: featured,
                      horizontal: horizontal,
                      style: style,
                      onSelected: () => onSelected(service),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
    }
  }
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
        : image.scheme == 'asset'
        ? Image.asset(
            image.path,
            width: width,
            height: height,
            fit: BoxFit.cover,
            filterQuality: FilterQuality.high,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => fallback(),
          )
        : BaseNetworkImage(
            url: image.toString(),
            thumbnail: true,
            width: width,
            height: height,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            errorBuilder: (_) => fallback(),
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
