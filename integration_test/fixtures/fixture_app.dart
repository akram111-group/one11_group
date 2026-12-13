import 'package:flutter/widgets.dart';
import 'package:one11_group/core/data/utils/flavor_settings.dart';
import 'package:one11_group/core/utils/font_licenses.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'safety_box_fixture.dart';

/// Install in-memory authentication before the router/guards are constructed.
Future<SafetyBoxFixture> startFixtureApp() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  await configureInjection(getFlavorSettings().environment);
  final fixture = await SafetyBoxFixture.install();
  runApp(const App());
  return fixture;
}
