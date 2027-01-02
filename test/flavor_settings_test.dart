import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/flavor_settings.dart';
import 'package:one11_group/injection.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  const cases = [
    (FlavorType.dev, 'dev', '.dev', DevConfiguration),
    (FlavorType.staging, 'staging', '.stg', StagingConfiguration),
    (FlavorType.prod, 'prod', '', ProductionConfiguration),
  ];

  test('compile-time flavor selects the matching environment', () {
    const expected = String.fromEnvironment('EXPECTED_FLAVOR');
    if (expected.isNotEmpty) {
      expect(appFlavor, expected);
    }
    final selected = expected.isNotEmpty ? expected : (appFlavor ?? 'dev');
    expect(
      getFlavorSettings().environment,
      selected == 'stg' ? 'staging' : selected,
    );
  });

  for (final (flavor, environment, suffix, configurationType) in cases) {
    test(
      '$environment selects matching injection and Firebase options',
      () async {
        addTearDown(() async {
          debugDefaultTargetPlatformOverride = null;
          await resetInjection();
        });
        final settings = FlavorSettings(flavor);
        expect(settings.environment, environment);
        await configureInjection(settings.environment);
        final configuration = getIt<Configuration>();
        expect(configuration.runtimeType, configurationType);
        expect(getIt<Dio>().options.baseUrl, configuration.baseUrl);
        final declaration = File('env/$environment.env')
            .readAsLinesSync()
            .firstWhere((line) => line.trimLeft().startsWith('API_BASE_URL='));
        var expectedUrl = declaration
            .substring(declaration.indexOf('=') + 1)
            .trim();
        if ((expectedUrl.startsWith('"') && expectedUrl.endsWith('"')) ||
            (expectedUrl.startsWith("'") && expectedUrl.endsWith("'"))) {
          expectedUrl = expectedUrl.substring(1, expectedUrl.length - 1);
        }
        expect(
          configuration.baseUrl,
          expectedUrl,
          reason:
              'Envied output is stale: run dart run build_runner clean, '
              'then bash scripts/generate.sh after changing env files.',
        );

        final dev = flavor == FlavorType.dev;
        final projectId = dev ? 'group-bd58e' : 'divine-tempo-442206-d6';
        final sender = dev ? '1008179026250' : '503631575209';
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final android = settings.firebaseOptions;
        expect(android.projectId, projectId);
        expect(android.messagingSenderId, sender);
        expect(android.appId, startsWith('1:$sender:android:'));

        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final ios = settings.firebaseOptions;
        expect(ios.projectId, projectId);
        expect(ios.messagingSenderId, sender);
        expect(ios.iosBundleId, 'com.mutanttech.one11group$suffix');
        expect(ios.appId, startsWith('1:$sender:ios:'));
        if (dev) {
          expect(
            android.appId,
            '1:1008179026250:android:5fc79cf35bd66d7ada49b3',
          );
          expect(ios.appId, '1:1008179026250:ios:6f007c6b590cb32bda49b3');
        }
      },
    );
  }

  test('Firebase app registrations are distinct across flavors', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        {
          for (final item in cases)
            FlavorSettings(item.$1).firebaseOptions.appId,
        }.length,
        3,
      );
    }
  });
}
