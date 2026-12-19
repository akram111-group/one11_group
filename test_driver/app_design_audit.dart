import 'dart:io';
import 'package:flutter_driver/flutter_driver.dart';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => runDesignAuditDriver('ios');
Future<void> runDesignAuditDriver(String platform) async {
  // Screenshots are exported below. Logging their RPC payloads duplicates
  // hundreds of megabytes of image bytes in the driver's command log.
  final driver = await FlutterDriver.connect(logCommunicationToFile: false);
  await integrationDriver(
    driver: driver,
    writeResponseOnFailure: true,
    responseDataCallback: (data) async {
      await writeResponseData(compactDesignAuditResponse(data));
    },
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
}

/// Keep report size independent of image resolution; PNGs are saved separately.
Map<String, dynamic> compactDesignAuditResponse(Map<String, dynamic>? data) => {
  ...?data,
  if (data?['screenshots'] case final List screenshots)
    'screenshots': [
      for (final screenshot in screenshots)
        {
          'screenshotName': screenshot['screenshotName'],
          'byteCount': (screenshot['bytes'] as List).length,
        },
    ],
};
