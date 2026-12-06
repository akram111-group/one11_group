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
  const projectId = 'divine-tempo-442206-d6';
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

        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final android = settings.firebaseOptions;
        expect(android.projectId, projectId);
        expect(android.appId, contains(':android:'));

        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final ios = settings.firebaseOptions;
        expect(ios.projectId, projectId);
        expect(ios.iosBundleId, 'com.mutanttech.one11group$suffix');
        expect(ios.appId, contains(':ios:'));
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
