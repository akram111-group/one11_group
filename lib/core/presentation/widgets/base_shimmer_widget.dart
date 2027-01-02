import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../utils/ext/build_context_ext.dart';

/// One animated mask per loading section, with a single accessible label.
class BaseShimmerWidget extends StatelessWidget {
  const BaseShimmerWidget({required this.child, super.key});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? Colors.grey.shade800 : Colors.grey.shade300;
    return Semantics(
      label: context.l10n.loading_content,
      excludeSemantics: true,
      child: MediaQuery.disableAnimationsOf(context)
          ? ColorFiltered(
              colorFilter: ColorFilter.mode(base, BlendMode.srcIn),
              child: child,
            )
          : Shimmer.fromColors(
              baseColor: base,
              highlightColor: dark
                  ? Colors.grey.shade700
                  : Colors.grey.shade100,
              direction: Directionality.of(context) == TextDirection.rtl
                  ? ShimmerDirection.rtl
                  : ShimmerDirection.ltr,
              child: child,
            ),
    );
  }
}

class SkeletonBlock extends StatelessWidget {
  const SkeletonBlock({required this.height, this.radius = 8, super.key});
  final double height, radius;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
    ),
  );
}

/// Rows for text lists, optionally with a leading thumbnail.
class ListSkeleton extends StatelessWidget {
  const ListSkeleton({
    this.count = 3,
    this.thumbnail = false,
    this.header,
    super.key,
  });
  final int count;
  final bool thumbnail;
  final Widget? header;

  @override
  Widget build(BuildContext context) => BaseShimmerWidget(
    child: Column(
      children: [
        if (header case final Widget heading) heading,
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                if (thumbnail) ...[
                  const SizedBox(
                    width: 84,
                    child: SkeletonBlock(height: 84, radius: 12),
                  ),
                  const SizedBox(width: 12),
                ],
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FractionallySizedBox(
                        widthFactor: .48,
                        child: SkeletonBlock(height: 12),
                      ),
                      SizedBox(height: 10),
                      SkeletonBlock(height: 16),
                      SizedBox(height: 8),
                      FractionallySizedBox(
                        widthFactor: .72,
                        child: SkeletonBlock(height: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
