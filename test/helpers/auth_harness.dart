import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';

Future<void> loadAuthFonts() async {
  final poppins = FontLoader('Poppins');
  for (final weight in ['Light', 'Regular', 'Medium', 'SemiBold', 'Bold']) {
    poppins.addFont(
      rootBundle.load('assets/fonts/Poppins/Poppins-$weight.ttf'),
    );
  }
  await poppins.load();
  await (FontLoader(
    'Nunito',
  )..addFont(rootBundle.load('assets/fonts/Nunito/Nunito-Regular.ttf'))).load();
}

Future<GlobalKey> pumpAuthApp(
  WidgetTester tester, {
  required PageRouteInfo route,
  LanguageEnum language = LanguageEnum.english,
  ThemeMode theme = ThemeMode.light,
  Future<void> Function()? afterInjection,
  bool settleRoute = true,
}) async {
  await configureInjection('dev');
  await afterInjection?.call();
  await getIt<AppSettings>().setLanguage(language);
  await getIt<AppSettings>().setThemeMode(theme);
  final preview = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key: preview, child: const App()));
  await tester.pumpAndSettle();
  unawaited(getIt<AppRouter>().push(route));
  if (settleRoute) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
  await tester.runAsync(
    () => precacheImage(
      Assets.icons.png.auth.logo.provider(),
      tester.element(find.byType(Scaffold).last),
    ),
  );
  if (settleRoute) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return preview;
}
