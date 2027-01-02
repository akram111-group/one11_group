import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:injectable/injectable.dart';
import 'package:share_plus/share_plus.dart';

@lazySingleton
class AppShareUtils {
  Future<ShareResult> sharePdf(
    BuildContext context,
    Uint8List bytes,
    String filename,
  ) => SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(bytes, name: filename, mimeType: 'application/pdf'),
      ],
      fileNameOverrides: [filename],
      sharePositionOrigin: _origin(context),
    ),
  );

  Rect? _origin(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    return box == null ? null : box.localToGlobal(Offset.zero) & box.size;
  }

  Future<ShareResult> shareText(BuildContext context, String text) {
    return SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: _origin(context)),
    );
  }
}
