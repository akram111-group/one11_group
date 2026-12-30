import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_system_ui.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/property.dart';
import 'property_photo_carousel.dart';
import 'property_shared.dart';
import 'property_styles.dart';

class PropertyDetailHero extends StatefulWidget {
  const PropertyDetailHero({
    required this.property,
    required this.onBack,
    required this.onShare,
    super.key,
  });
  final Property property;
  final VoidCallback onBack;
  final ValueChanged<BuildContext>? onShare;
  @override
  State<PropertyDetailHero> createState() => _PropertyDetailHeroState();
}

class _PropertyDetailHeroState extends State<PropertyDetailHero> {
  final _controller = PageController(keepPage: false);
  int _index = 0;
  bool _gallery = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(PropertyDetailHero oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_index >= widget.property.images.length) {
      _index = widget.property.images.isEmpty
          ? 0
          : widget.property.images.length - 1;
    }
  }

  Future<void> _photos() async {
    final property = widget.property;
    if (_gallery || property.images.isEmpty) return;
    _gallery = true;
    var selected = _index;
    try {
      await showDialog<void>(
        context: context,
        useRootNavigator: true,
        useSafeArea: false,
        builder: (dialog) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppSystemUi.forSurface(dialog.colors.surface),
          child: Dialog.fullscreen(
            backgroundColor: dialog.colors.surface,
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    flex: 3,
                    child: _GalleryPages(
                      images: property.images,
                      initialIndex: selected,
                      onPageChanged: (index) => selected = index,
                    ),
                  ),
                  if (property.images.length < (property.sourcePhotoCount ?? 0))
                    Flexible(
                      flex: 2,
                      child: SingleChildScrollView(
                        child: Padding(
                          padding: EdgeInsets.all(20.0.wMin),
                          child: Text(
                            context.l10n.property_photos_pending,
                            style: PropertyStyles.text(
                              context,
                              AppTypography.propertySupporting,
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
      );
      if (mounted &&
          _controller.hasClients &&
          property.id == widget.property.id &&
          selected < widget.property.images.length) {
        _controller.jumpToPage(selected);
      }
    } finally {
      _gallery = false;
    }
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 366.86 / 275.378,
    child: Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: widget.property.images.isEmpty ? null : _photos,
            child: PropertyPhotoCarousel(
              key: const ValueKey('property-hero-photos'),
              images: widget.property.images,
              controller: _controller,
              onPageChanged: (index) => setState(() => _index = index),
            ),
          ),
        ),
        Positioned(
          top: MediaQuery.viewPaddingOf(context).top + 4.0.hMax,
          left: 16.0.wMin,
          right: 16.0.wMin,
          child: Row(
            children: [
              PropertyAction(
                key: const ValueKey('property-back'),
                icon: 'detail_back',
                label: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: widget.onBack,
                white: true,
              ),
              const Spacer(),
              Builder(
                builder: (anchor) => PropertyAction(
                  key: const ValueKey('property-share'),
                  icon: 'share',
                  label: context.l10n.property_share,
                  onPressed: widget.onShare == null
                      ? null
                      : () => widget.onShare!(anchor),
                  white: true,
                  size: 19,
                ),
              ),
            ],
          ),
        ),
        if (widget.property.images.isNotEmpty)
          PositionedDirectional(
            end: 16.0.wMin,
            bottom: 8.0.hMax,
            child: InkWell(
              key: const ValueKey('property-photos'),
              onTap: _photos,
              borderRadius: BorderRadius.circular(100),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Container(
                    decoration: BoxDecoration(
                      color: context.colors.white,
                      boxShadow: PropertyStyles.photoShadows(context),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: 12.0.wMin,
                      vertical: 6.0.hMax,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        PropertyStyles.icon(context, 'detail_photos', size: 15),
                        if (widget.property.sourcePhotoCount != null) ...[
                          SizedBox(width: 6.0.wMin),
                          Text(
                            '${PropertyStyles.number(context, _index + 1)} / ${PropertyStyles.number(context, widget.property.sourcePhotoCount)}',
                            textDirection: TextDirection.ltr,
                            style: PropertyStyles.text(
                              context,
                              AppTypography.propertyDisclaimer.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              color: context.colors.ink900,
                            ),
                          ),
                        ],
                      ],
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

class _GalleryPages extends StatefulWidget {
  const _GalleryPages({
    required this.images,
    required this.initialIndex,
    required this.onPageChanged,
  });
  final List<Uri> images;
  final int initialIndex;
  final ValueChanged<int> onPageChanged;

  @override
  State<_GalleryPages> createState() => _GalleryPagesState();
}

class _GalleryPagesState extends State<_GalleryPages> {
  late final _controller = PageController(
    initialPage: widget.initialIndex,
    keepPage: false,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  late int _index = widget.initialIndex;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          const CloseButton(),
          Expanded(
            child: Text(
              context.l10n.property_photos,
              style: PropertyStyles.text(
                context,
                AppTypography.propertySection,
              ),
            ),
          ),
          if (widget.images.length > 1)
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0.wMin),
              child: Text(
                '${PropertyStyles.number(context, _index + 1)} / ${PropertyStyles.number(context, widget.images.length)}',
                textDirection: TextDirection.ltr,
                style: PropertyStyles.text(
                  context,
                  AppTypography.propertySupporting,
                ),
              ),
            ),
        ],
      ),
      Expanded(
        child: PageView.builder(
          controller: _controller,
          itemCount: widget.images.length,
          onPageChanged: (index) {
            setState(() => _index = index);
            widget.onPageChanged(index);
          },
          itemBuilder: (context, index) => InteractiveViewer(
            child: SizedBox.expand(
              child: PropertyImage(
                image: widget.images[index],
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
