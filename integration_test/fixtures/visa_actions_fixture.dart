import 'dart:async';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:one11_group/core/utils/app_share_utils.dart';
import 'package:one11_group/core/utils/launcher_utils.dart';

/// Captures outbound actions; never shares data or launches a browser in tests.
class VisaShareFixture extends AppShareUtils {
  String? text;
  int calls = 0;
  bool fail = false;
  Completer<ShareResult>? pending;
  @override
  Future<ShareResult> shareText(BuildContext context, String text) async {
    calls++;
    this.text = text;
    if (fail) throw Exception('Fixture share failed');
    return pending == null
        ? const ShareResult('fixture', ShareResultStatus.success)
        : await pending!.future;
  }
}

class VisaLauncherFixture extends LauncherUtils {
  Uri? uri;
  bool opened = true;
  @override
  Future<bool> openWebsite(Uri uri) async {
    this.uri = uri;
    return opened;
  }
}
