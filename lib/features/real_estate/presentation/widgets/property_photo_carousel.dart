import 'package:flutter/material.dart';

import '../../../../core/utils/ext/build_context_ext.dart';
import 'property_shared.dart';

class PropertyPhotoCarousel extends StatefulWidget {
  const PropertyPhotoCarousel({
    super.key,
    required this.images,
    this.thumbnail = false,
    this.controller,
    this.onPageChanged,
  });

  final List<Uri> images;
  final bool thumbnail;
  final PageController? controller;
  final ValueChanged<int>? onPageChanged;

  @override
  State<PropertyPhotoCarousel> createState() => _PropertyPhotoCarouselState();
}

class _PropertyPhotoCarouselState extends State<PropertyPhotoCarousel> {
  int _index = 0;

  @override
  void didUpdateWidget(PropertyPhotoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.images.length < 2) _index = 0;
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.images;
    if (photos.length < 2) {
      return PropertyImage(
        image: photos.firstOrNull ?? Uri(),
        thumbnail: widget.thumbnail,
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: widget.controller,
          itemCount: photos.length,
          onPageChanged: (index) {
            setState(() => _index = index);
            widget.onPageChanged?.call(index);
          },
          itemBuilder: (_, i) =>
              PropertyImage(image: photos[i], thumbnail: widget.thumbnail),
        ),
        if (photos.length <= 6)
          PositionedDirectional(
            start: 16,
            bottom: 20,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.colors.blackAlpha45,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < photos.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          width: i == _index ? 14 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: context.colors.white.withValues(
                              alpha: i == _index ? 1 : .55,
                            ),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
