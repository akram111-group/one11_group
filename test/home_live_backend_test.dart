import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/features/home/data/datasources/home_remote_datasource.dart';
import 'package:one11_group/features/home/data/datasources/local/home_design_content.dart';
import 'package:one11_group/features/home/data/repositories/home_repository_impl.dart';
import 'package:one11_group/features/news/data/datasources/news_remote_datasource.dart';
import 'package:one11_group/features/news/data/repositories/news_repository_impl.dart';
import 'package:one11_group/features/services/data/datasources/services_remote_datasource.dart';
import 'package:one11_group/features/services/data/repositories/services_repository_impl.dart';
import 'package:one11_group/features/services/data/repositories/service_detail_repository_impl.dart';
import 'package:one11_group/features/services/domain/entities/service_detail.dart';

class _Configuration implements Configuration {
  @override
  String get baseUrl => 'https://app111.mutant.ae/api/';
}

class _LiveHttp extends HttpOverrides {}

void main() {
  test('opt-in anonymous live Home client acceptance', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final config = _Configuration();
      final dio = Dio(
        BaseOptions(
          baseUrl: config.baseUrl,
          headers: {'Accept': 'application/json'},
          followRedirects: false,
          connectTimeout: const Duration(seconds: 25),
          receiveTimeout: const Duration(seconds: 25),
        ),
      );
      addTearDown(() => dio.close(force: true));
      final auth = AuthBloc(
        storage: TokenStorage(const FlutterSecureStorage()),
      );
      addTearDown(auth.close);
      final repository = HomeRepositoryImpl(
        HomeRemoteDataSource(dio, config),
        config,
        HomeDesignContent(),
        auth,
      );
      final home = (await repository.getOverview()).getOrElse(
        () => throw StateError('Live Home failed'),
      );
      expect(home.services, isNotEmpty);
      expect(
        home.services.every((s) => s.id > 0 && s.englishName.isNotEmpty),
        isTrue,
      );
      final search = (await repository.searchServices(
        'passport',
      )).getOrElse(() => throw StateError('Live search failed'));
      expect(search.page, 1);
      expect(search.services.length, lessThanOrEqualTo(10));
      final services = ServicesRepositoryImpl(
        ServicesRemoteDataSource(dio, config),
        config,
        auth,
      );
      final all = (await services.getCatalogue()).getOrElse(
        () => throw StateError('Live catalogue failed'),
      );
      expect(all.services, isNotEmpty);
      final information = all.categories.singleWhere(
        (c) => c.id == 'information',
      );
      final filtered = (await services.getCatalogue(
        category: information,
        categories: all.categories,
      )).getOrElse(() => throw StateError('Live Information filter failed'));
      expect(filtered.services, isNotEmpty);
      expect(filtered.services.every((s) => s.category == information), isTrue);
      final immigration = all.services
          .firstWhere((s) => s.id == 'passport-renewal')
          .category;
      final passports = (await services.getCatalogue(
        query: 'passport',
        category: immigration,
        categories: all.categories,
      )).getOrElse(() => throw StateError('Combined filter failed'));
      expect(passports.services.map((s) => s.id), contains('passport-renewal'));
      expect(
        passports.services.every((s) => s.category == immigration),
        isTrue,
      );
      final details = ServiceDetailRepositoryImpl(
        ServicesRemoteDataSource(dio, config),
      );
      for (final service in PublicService.values) {
        final detail = (await details.getDetail(
          service.slug,
        )).getOrElse(() => fail('Live detail failed for ${service.slug}'));
        expect(
          detail.name,
          all.services.singleWhere((s) => s.id == service.slug).name,
        );
        expect(detail.intro, isNotEmpty);
        expect(detail.description, isNotEmpty);
        expect(detail.steps, isNotEmpty);
      }
      final news = NewsRepositoryImpl(
        NewsRemoteDataSource(dio, config),
        config,
      );
      final catalogue = (await news.getCatalogue()).getOrElse(
        () => throw StateError('Live News failed'),
      );
      if (catalogue.articles.isNotEmpty) {
        final detail = (await news.getArticle(
          catalogue.articles.first.id,
        )).getOrElse(() => throw StateError('Live News detail failed'));
        expect(detail.article.id, catalogue.articles.first.id);
      }
      expect(
        dio.options.headers.keys.any((k) => k.toLowerCase() == 'authorization'),
        isFalse,
      );
    }, _LiveHttp());
  }, skip: !const bool.fromEnvironment('RUN_HOME_LIVE_READS'));
}
