import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => runDesignAuditDriver('ios');
Future<void> runDesignAuditDriver(String platform) => integrationDriver(
  onScreenshot: (name, bytes, [arguments]) async {
    final screenshotName = platform == 'android'
        ? name.replaceAll('ios', 'android')
        : name;
    final file = File('output/app-audit/$platform/$screenshotName.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes);
    return bytes.isNotEmpty;
  },
);
