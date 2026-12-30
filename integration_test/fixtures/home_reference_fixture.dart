import 'package:dio/dio.dart';
import 'package:one11_group/core/data/repositories/portal_access_repository_impl.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/domain/repositories/portal_access_repository.dart';
import 'package:one11_group/features/account/domain/entities/account_overview.dart';
import 'package:one11_group/features/appointments/data/datasources/appointments_remote_datasource.dart';
import 'package:one11_group/features/community/data/datasources/community_remote_datasource.dart';
import 'package:one11_group/features/community/data/repositories/community_browse_repository_impl.dart';
import 'package:one11_group/features/community/domain/repositories/community_browse_repository.dart';
import 'package:one11_group/features/home/data/datasources/home_remote_datasource.dart';
import 'package:one11_group/features/home/data/datasources/local/home_design_content.dart';
import 'package:one11_group/features/home/data/repositories/home_repository_impl.dart';
import 'package:one11_group/features/home/domain/repositories/home_repository.dart';
import 'package:one11_group/features/news/data/datasources/news_remote_datasource.dart';
import 'package:one11_group/features/news/data/repositories/news_repository_impl.dart';
import 'package:one11_group/features/news/domain/repositories/news_repository.dart';
import 'package:one11_group/features/suggestion/data/datasources/suggestion_remote_datasource.dart';
import 'package:one11_group/features/suggestion/data/repositories/suggestion_repository_impl.dart';
import 'package:one11_group/features/suggestion/domain/repositories/suggestion_repository.dart';
import 'package:one11_group/injection.dart';
import 'biometric_fixture.dart';
import 'community_fixture.dart';
import 'cms_fixture.dart';
import 'content_backend_fixture.dart';
import 'home_backend_fixture.dart';

/// Runs the production client/repositories with isolated HTTP and session storage.
class HomeReferenceFixture {
  HomeReferenceFixture._(
    this.session,
    this.dio,
    this.homeDio,
    this.content,
    this.home,
  );
  final BiometricFixtureSession session;
  final Dio dio, homeDio;
  final ContentFixtureAdapter content;
  final HomeFixtureAdapter home;
  static Future<HomeReferenceFixture> install({
    bool authenticated = true,
    Set<String> roles = const {'Client'},
    Set<int> joinedIds = const {},
  }) async {
    await CmsFixture().install();
    final session = await BiometricFixtureSession.install();
    session.account.overview = AccountOverview(
      userId: 101,
      roles: roles,
      name: 'Fixture Client',
      email: 'fixture@example.com',
    );
    if (!authenticated) await session.auth.signOut();
    final configuration = ContentFixtureConfiguration();
    final content = ContentFixtureAdapter()..joinedCommunityIds = joinedIds;
    final home = HomeFixtureAdapter();
    final dio = Dio(
      BaseOptions(
        baseUrl: configuration.baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = content;
    final homeDio = Dio(
      BaseOptions(
        baseUrl: configuration.baseUrl,
        headers: {'Accept': 'application/json'},
      ),
    )..httpClientAdapter = home;
    for (final client in [dio, homeDio]) {
      client.interceptors.add(
        AuthInterceptor(session.storage, session.auth, configuration.baseUrl),
      );
    }
    await getIt.unregister<AppointmentsRemoteDataSource>();
    getIt.registerSingleton<AppointmentsRemoteDataSource>(
      AppointmentsRemoteDataSource(dio, configuration),
    );
    await getIt.unregister<HomeRepository>();
    getIt.registerSingleton<HomeRepository>(
      HomeRepositoryImpl(
        HomeRemoteDataSource(homeDio, configuration),
        configuration,
        HomeDesignContent(),
        session.auth,
      ),
    );
    await getIt.unregister<PortalAccessRepository>();
    getIt.registerSingleton<PortalAccessRepository>(
      PortalAccessRepositoryImpl(session.auth, session.account),
    );
    await getIt.unregister<CommunityBrowseRepository>();
    getIt.registerSingleton<CommunityBrowseRepository>(
      CommunityBrowseRepositoryImpl(
        CommunityRemoteDataSource(dio, configuration),
        session.auth,
      ),
    );
    await getIt.unregister<NewsRepository>();
    getIt.registerSingleton<NewsRepository>(
      NewsRepositoryImpl(
        NewsRemoteDataSource(dio, configuration),
        configuration,
      ),
    );
    await getIt.unregister<SuggestionRepository>();
    getIt.registerSingleton<SuggestionRepository>(
      SuggestionRepositoryImpl(SuggestionRemoteDataSource(dio, configuration)),
    );
    await CommunityFixture.install();
    return HomeReferenceFixture._(session, dio, homeDio, content, home);
  }

  void close() {
    dio.close(force: true);
    homeDio.close(force: true);
  }
}
