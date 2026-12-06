import 'package:envied/envied.dart';
import 'package:injectable/injectable.dart';

import '../../domain/utils/app_environment.dart';

part 'configuration.g.dart';

abstract class Configuration {
  String get baseUrl;
}

@LazySingleton(as: Configuration, env: [AppEnvironment.dev])
@Envied(path: 'env/dev.env')
class DevConfiguration implements Configuration {
  @override
  @EnviedField(varName: 'API_BASE_URL')
  final String baseUrl = _DevConfiguration.baseUrl;
}

@LazySingleton(as: Configuration, env: [AppEnvironment.staging])
@Envied(path: 'env/staging.env')
class StagingConfiguration implements Configuration {
  @override
  @EnviedField(varName: 'API_BASE_URL')
  final String baseUrl = _StagingConfiguration.baseUrl;
}

@LazySingleton(as: Configuration, env: [AppEnvironment.prod])
@Envied(path: 'env/prod.env')
class ProductionConfiguration implements Configuration {
  @override
  @EnviedField(varName: 'API_BASE_URL')
  final String baseUrl = _ProductionConfiguration.baseUrl;
}
