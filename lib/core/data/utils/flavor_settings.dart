import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';

import '../../domain/utils/app_environment.dart';
import '../../utils/firebase_generated/firebase_options_dev.dart' as dev;
import '../../utils/firebase_generated/firebase_options_stg.dart' as stg;
import '../../utils/firebase_generated/firebase_options_prod.dart' as prod;

enum FlavorType { dev, staging, prod }

class FlavorSettings {
  const FlavorSettings(this.flavorType);
  final FlavorType flavorType;

  String get environment => switch (flavorType) {
    FlavorType.dev => AppEnvironment.dev,
    FlavorType.staging => AppEnvironment.staging,
    FlavorType.prod => AppEnvironment.prod,
  };

  FirebaseOptions get firebaseOptions => switch (flavorType) {
    FlavorType.dev => dev.DefaultFirebaseOptions.currentPlatform,
    FlavorType.staging => stg.DefaultFirebaseOptions.currentPlatform,
    FlavorType.prod => prod.DefaultFirebaseOptions.currentPlatform,
  };
}

FlavorSettings getFlavorSettings() {
  const defined = String.fromEnvironment('APP_ENV', defaultValue: 'dev');
  return FlavorSettings(switch (appFlavor ?? defined) {
    'dev' => FlavorType.dev,
    'stg' || 'staging' => FlavorType.staging,
    'prod' => FlavorType.prod,
    final value => throw ArgumentError('Unknown environment: $value'),
  });
}
