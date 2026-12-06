import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'injection.config.dart';

final GetIt getIt = GetIt.instance;

@InjectableInit(
  initializerName: r'$initGetIt',
  preferRelativeImports: true,
  asExtension: false,
)
Future<void> configureInjection(String environment) async {
  await $initGetIt(getIt, environment: environment);
  await getIt.allReady();
}

Future<void> resetInjection() => getIt.reset();
