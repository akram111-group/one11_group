import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../utils/ext/screen_utils_ext.dart';
import '../../../utils/ext/build_context_ext.dart';
import '../../../theme/app_radius.dart';

abstract final class BaseSheet {
  /// Root sheets already include the device inset, even when the caller is
  /// inside a tab whose navigation bar has consumed that inset.
  static double rootBottomPadding(BuildContext context, double target) {
    final root = Navigator.of(context, rootNavigator: true);
    return math.max(0, target - MediaQuery.viewPaddingOf(root.context).bottom);
  }

  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    EdgeInsetsGeometry? padding,
    bool useRootNavigator = false,
    bool? showDragHandle,
    bool scrollable = true,
  }) => showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: useRootNavigator,
    showDragHandle: showDragHandle,
    barrierColor: context.colors.blackAlpha50,
    constraints: const BoxConstraints(maxWidth: 600),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.section.r),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    useSafeArea: true,
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: scrollable
            ? SingleChildScrollView(
                padding:
                    padding ??
                    EdgeInsetsDirectional.fromSTEB(
                      24.0.w,
                      8.0.hMax,
                      24.0.w,
                      24.0.hMax,
                    ),
                child: builder(context),
              )
            : Padding(
                padding:
                    padding ??
                    EdgeInsetsDirectional.fromSTEB(
                      24.0.w,
                      8.0.hMax,
                      24.0.w,
                      24.0.hMax,
                    ),
                child: builder(context),
              ),
      ),
    ),
  );
}
