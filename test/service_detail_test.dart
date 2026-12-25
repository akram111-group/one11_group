import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/services/data/datasources/services_remote_datasource.dart';
import 'package:one11_group/features/services/data/repositories/service_detail_repository_impl.dart';
import 'package:one11_group/features/services/data/repositories/services_repository_impl.dart';
import 'package:one11_group/features/services/domain/entities/service_detail.dart';
import 'package:one11_group/features/services/domain/repositories/services_repository.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import 'helpers/auth_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  late HomeBackendFixture fixture;
  late ServicesRemoteDataSource remote;
  var failDetail = false;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    fixture = HomeBackendFixture();
    failDetail = false;
    remote = ServicesRemoteDataSource(fixture.dio, fixture.configuration);
    fixture.adapter.handler = (r) async {
      if (r.path == 'services/category') {
        return HomeFixtureAdapter.json({'categories': []});
      }
      if (r.path == 'services') {
        return HomeFixtureAdapter.json({'services': HomeFixtureAdapter.cards});
      }
      if (failDetail) return HomeFixtureAdapter.json({}, status: 503);
      final item = HomeFixtureAdapter.cards.singleWhere(
        (row) => r.path == 'services/${row['slug']}',
      );
      return HomeFixtureAdapter.json({
        'id': item['id'],
        'name': item['en_name'],
        'intro': '<p>Introduction &amp; details</p><script>bad()</script>',
        'description': 'Service information',
        'stepsProcedure': '<b>First step</b>',
      });
    };
  });
  tearDown(() async {
    await resetInjection();
    fixture.close();
  });
  Future<void> install() async {
    await fixture.install();
    await getIt.unregister<ServicesRemoteDataSource>();
    getIt.registerSingleton<ServicesRemoteDataSource>(remote);
    await getIt.unregister<ServicesRepository>();
    getIt.registerSingleton<ServicesRepository>(
      ServicesRepositoryImpl(remote, fixture.configuration, fixture.auth),
    );
  }

  for (final service in PublicService.values) {
    for (final fromHome in [true, false]) {
      testWidgets(
        '${service.slug} from ${fromHome ? 'Quick Access' : 'catalogue'} opens public details',
        (tester) async {
          final visa = service == PublicService.visaApplication;
          await pumpAuthApp(
            tester,
            route: fromHome
                ? const HomeRoute()
                : const HomeRoute(children: [ServicesRoute()]),
            language: fromHome ? LanguageEnum.english : LanguageEnum.arabic,
            theme: fromHome ? ThemeMode.light : ThemeMode.dark,
            afterInjection: install,
          );
          final key = fromHome
              ? 'home-service-${visa ? 'visa' : 'attestation'}'
              : 'catalogue-service-${service.slug}';
          final target = find.byKey(ValueKey(key));
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(getIt<AppRouter>().current.name, ServiceDetailRoute.name);
          expect(
            fixture.adapter.requests.last.uri.path,
            '/api/services/${service.slug}',
          );
          expect(
            fixture.adapter.requests.last.headers['Authorization'],
            isNull,
          );
          expect(find.text('Introduction & details'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('service-check-visa')),
            visa ? findsOneWidget : findsNothing,
          );
          final steps = find.byType(ExpansionTile).last;
          await tester.ensureVisible(steps);
          await tester.tap(steps);
          await tester.pumpAndSettle();
          expect(find.text('First step'), findsOneWidget);
          expect(find.byKey(const ValueKey('service-adviser')), findsOneWidget);
          if (visa) {
            final check = find.byKey(const ValueKey('service-check-visa'));
            await tester.ensureVisible(check);
            await tester.pumpAndSettle();
            await tester.tap(check);
            await tester.pumpAndSettle();
            expect(getIt<AppRouter>().current.name, VisaRoute.name);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('retry reloads a failed public detail', (tester) async {
    failDetail = true;
    await pumpAuthApp(
      tester,
      route: ServiceDetailRoute(slug: 'document-attestation'),
      afterInjection: install,
    );
    failDetail = false;
    tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
    await tester.pumpAndSettle();
    expect(find.text('Introduction & details'), findsOneWidget);
  });

  test(
    'invalid slugs and malformed or mismatched responses are rejected',
    () async {
      expect(PublicService.fromSlug('../profile'), isNull);
      final repository = ServiceDetailRepositoryImpl(remote);
      for (final data in [
        {'id': 6, 'name': 'Empty'},
        {'id': 0, 'name': 'Example', 'intro': 'text'},
        {'id': 6, 'name': 'Mismatch', 'intro': 'text', 'slug': 'different'},
      ]) {
        fixture.adapter.handler = (_) async => HomeFixtureAdapter.json(data);
        expect(
          (await repository.getDetail(PublicService.attestation)).isLeft(),
          isTrue,
        );
      }
    },
  );
}
