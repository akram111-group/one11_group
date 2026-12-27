import 'package:flutter/material.dart';
import '../../../../core/theme/typography_tokens.dart';
import '../../../../core/utils/ext/build_context_ext.dart';
import '../../../../core/utils/ext/screen_utils_ext.dart';
import '../../domain/entities/property.dart';
import 'property_shared.dart';
import 'property_styles.dart';

class PropertyDetailHero extends StatefulWidget {
  const PropertyDetailHero({
    required this.property,
    required this.onBack,
    required this.saved,
    required this.onSave,
    required this.onShare,
    super.key,
  });
  final Property property;
  final bool saved;
  final VoidCallback onBack;
  final VoidCallback? onSave;
  final ValueChanged<BuildContext>? onShare;
  @override
  State<PropertyDetailHero> createState() => _PropertyDetailHeroState();
}

class _PropertyDetailHeroState extends State<PropertyDetailHero> {
  int _index = 0;
  bool _gallery = false;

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
    try {
      await showDialog<void>(
        context: context,
        useRootNavigator: true,
        builder: (dialog) => Dialog.fullscreen(
          child: SafeArea(
            child: Column(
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
                  ],
                ),
                Expanded(
                  flex: 3,
                  child: _GalleryPages(
                    images: property.images,
                    initialIndex: _index,
                  ),
                ),
                if (property.images.length < property.sourcePhotoCount)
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
      );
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
          child: widget.property.images.isEmpty
              ? PropertyImage(image: Uri())
              : PageView.builder(
                  key: const ValueKey('property-hero-photos'),
                  itemCount: widget.property.images.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (_, i) =>
                      PropertyImage(image: widget.property.images[i]),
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
              PropertyAction(
                key: const ValueKey('property-detail-save'),
                icon: 'detail_save',
                label: widget.saved
                    ? context.l10n.property_unsave
                    : context.l10n.property_save,
                onPressed: widget.onSave,
                white: true,
                selected: widget.saved,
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
  const _GalleryPages({required this.images, required this.initialIndex});
  final List<Uri> images;
  final int initialIndex;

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

  @override
  Widget build(BuildContext context) => PageView.builder(
    controller: _controller,
    itemCount: widget.images.length,
    itemBuilder: (context, index) => InteractiveViewer(
      child: Center(
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: PropertyImage(image: widget.images[index]),
        ),
      ),
    ),
  );
}
