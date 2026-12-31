import '../../integration_test/fixtures/cms_fixture.dart';
import 'design_access_fixture.dart';
import '../../integration_test/fixtures/catalogue_design_fixtures.dart';
import 'package:one11_group/features/services/domain/repositories/services_repository.dart';
import 'package:one11_group/features/services/data/repositories/design_services_repository.dart';
import 'package:one11_group/features/services/data/datasources/local/services_design_content.dart';
import 'package:one11_group/core/domain/repositories/portal_access_repository.dart';
import 'package:one11_group/features/community/domain/repositories/community_browse_repository.dart';
import 'package:one11_group/features/news/data/repositories/design_news_repository.dart';
import 'package:one11_group/features/news/data/datasources/local/news_design_content.dart';
import 'package:one11_group/features/news/domain/repositories/news_repository.dart';
import 'package:one11_group/features/suggestion/data/repositories/pending_suggestion_repository.dart';
import 'package:one11_group/features/suggestion/domain/repositories/suggestion_repository.dart';
import 'dart:async';
import 'package:one11_group/features/home/domain/repositories/home_repository.dart';
import 'package:one11_group/features/home/data/repositories/design_home_repository.dart';
import 'package:one11_group/features/home/data/datasources/local/home_design_content.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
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
  required PageRouteInfo? route,
  LanguageEnum language = LanguageEnum.english,
  ThemeMode theme = ThemeMode.light,
  Future<void> Function()? afterInjection,
  Widget Function(Widget app)? wrapApp,
  bool settleRoute = true,
  bool catalogueFixtures = true,
}) async {
  await configureInjection('dev');
  await CmsFixture().install();
  if (catalogueFixtures) await installCatalogueDesignFixtures();
  await getIt.unregister<ServicesRepository>();
  getIt.registerSingleton<ServicesRepository>(
    DesignServicesRepository(ServicesDesignContent()),
  );
  await getIt.unregister<HomeRepository>();
  getIt.registerSingleton<HomeRepository>(
    DesignHomeRepository(HomeDesignContent()),
  );
  await getIt.unregister<NewsRepository>();
  getIt.registerSingleton<NewsRepository>(
    DesignNewsRepository(NewsDesignContent()),
  );
  await getIt.unregister<SuggestionRepository>();
  getIt.registerSingleton<SuggestionRepository>(PendingSuggestionRepository());
  await getIt.unregister<PortalAccessRepository>();
  getIt.registerSingleton<PortalAccessRepository>(DesignPortalAccessFixture());
  await getIt.unregister<CommunityBrowseRepository>();
  getIt.registerSingleton<CommunityBrowseRepository>(
    DesignCommunityBrowseFixture(),
  );
  await afterInjection?.call();
  getIt<SettingsBloc>().add(SettingsLanguageChanged(language));
  await getIt<SettingsBloc>().stream.first;
  getIt<SettingsBloc>().add(SettingsThemeChanged(theme));
  await getIt<SettingsBloc>().stream.first;
  final preview = GlobalKey();
  await tester.pumpWidget(
    RepaintBoundary(
      key: preview,
      child: wrapApp?.call(const App()) ?? const App(),
    ),
  );
  await tester.pumpAndSettle();
  if (route != null) unawaited(getIt<AppRouter>().push(route));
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
