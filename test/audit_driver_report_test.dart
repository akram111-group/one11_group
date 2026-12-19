import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../test_driver/app_design_audit.dart';

void main() {
  test(
    'large screenshot payloads cannot inflate the persisted audit report',
    () {
      final bytes = List<int>.filled(1024 * 1024, 255);
      final original = {
        'timings': {'build': 12},
        'screenshots': [
          {'screenshotName': 'large-screen', 'bytes': bytes},
        ],
      };
      final report = compactDesignAuditResponse(original);
      final encoded = jsonEncode(report);

      // The old SDK report expanded these bytes into several megabytes of JSON.
      expect(encoded.length, lessThan(256));
      expect(report['timings'], {'build': 12});
      expect(report['screenshots'], [
        {'screenshotName': 'large-screen', 'byteCount': 1024 * 1024},
      ]);
      expect((original['screenshots'] as List).single['bytes'], same(bytes));
    },
  );

  test('audit responses without screenshots remain usable', () {
    expect(compactDesignAuditResponse(null), isEmpty);
    expect(compactDesignAuditResponse({'timings': 12}), {'timings': 12});
    expect(compactDesignAuditResponse({'screenshots': []}), {
      'screenshots': [],
    });
  });
}
