import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/cms/data/public_cms_repository_impl.dart';
import 'package:one11_group/features/home/presentation/blocs/home_statistics/home_statistics_bloc.dart';
import 'package:one11_group/features/support/data/services/support_contact_actions.dart';
import 'package:one11_group/features/support/presentation/blocs/support_tickets/support_tickets_bloc.dart';
import 'package:one11_group/features/support/domain/entities/support_ticket.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:dartz/dartz.dart' show Either, Right;
import '../integration_test/fixtures/cms_fixture.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import '../integration_test/fixtures/support_fixture.dart';
import 'helpers/auth_harness.dart';

class _Paged extends SupportFixture {
  @override
  Future<Either<Failure, SupportTicketPage>> getTickets({int page = 1}) async {
    loads++;
    return Right(
      SupportTicketPage(
        tickets: page == 1
            ? tickets.take(2).toList()
            : tickets.skip(1).toList(),
        page: page,
        lastPage: 2,
        total: 3,
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  test(
    'public CMS requests skip auth and map only valid phone, email and web URLs',
    () async {
      final fixture = HomeBackendFixture();
      addTearDown(fixture.close);
      final repository = PublicCmsRepositoryImpl(fixture.dio);
      fixture.adapter.handler = (request) async {
        expect(request.method, 'GET');
        expect(request.extra[AuthInterceptor.skipAuth], isTrue);
        expect(request.headers['Authorization'], isNull);
        return HomeFixtureAdapter.json({
          'data': switch (request.path) {
            'cms/public/footer' => {
              'email': 'support@example.org',
              'whatsapp_phone': '971500000000',
              'whatsapp_channel_url': 'https://whatsapp.com/channel/test',
              'facebook_url': 'javascript:alert(1)',
              'youtube_url': 'https://youtube.com/@org',
            },
            'cms/public/homepage-statistics' => {
              'statistics': [
                {'label': 'Customers', 'value': '24K+'},
                {'label': 'Partners', 'value': '72'},
              ],
            },
            _ => fail('Unexpected CMS endpoint'),
          },
        });
      };
      final footer = (await repository.contacts()).getOrElse(
        () => fail('contacts'),
      );
      final config = SupportContactConfig.fromFooter(footer);
      expect(config.email, 'support@example.org');
      expect(
        config.links[SupportContact.whatsapp].toString(),
        'https://wa.me/971500000000',
      );
      expect(
        config.links[SupportContact.whatsappChannel]?.path,
        '/channel/test',
      );
      expect(config.links[SupportContact.youtube]?.host, 'youtube.com');
      expect(config.links[SupportContact.facebook], isNull);
      final items = (await repository.statistics()).getOrElse(
        () => fail('stats'),
      );
      expect(items.map((item) => item.label), ['Customers', 'Partners']);
      expect(items.first.value, '24K+');
      fixture.adapter.handler = (_) async => HomeFixtureAdapter.json({
        'data': {'statistics': []},
      });
      expect(
        (await repository.statistics()).getOrElse(() => fail('cleared')),
        isEmpty,
      );
      expect(
        (await repository.contacts()).getOrElse(() => fail('empty')).socials,
        isEmpty,
      );
      fixture.adapter.handler = (_) async => HomeFixtureAdapter.json({
        'data': {
          'statistics': [
            {'label': 'Missing value'},
          ],
        },
      });
      expect((await repository.statistics()).isLeft(), isTrue);
    },
  );

  test('ticket pages merge by id and preserve the server count', () async {
    final fixture = _Paged();
    final bloc = SupportTicketsBloc(supportRepository: fixture);
    addTearDown(bloc.close);
    bloc.add(SupportTicketsRequested());
    await bloc.stream.firstWhere((s) => s is SupportTicketsSuccessful);
    expect(bloc.state.data, hasLength(2));
    expect(bloc.state.page?.total, 3);
    bloc.add(SupportTicketsMoreRequested());
    await bloc.stream.firstWhere((s) => s.page?.page == 2);
    expect(bloc.state.data?.map((t) => t.id), ['1', '2', '3']);
    expect(bloc.state.page?.hasMore, isFalse);
    expect(fixture.loads, 2);
  });

  testWidgets(
    'CMS renders extra statistics in order and an empty refresh clears the strip',
    (tester) async {
      final fixture = CmsFixture();
      fixture.items = [...fixture.items, (label: 'Offices', value: '8')];
      await pumpAuthApp(
        tester,
        route: const HomeRoute(),
        afterInjection: fixture.install,
      );
      expect(find.text('Offices'), findsOneWidget);
      expect(find.text('8'), findsOneWidget);
      final strip = find.byKey(const ValueKey('home-statistics'));
      expect(strip, findsOneWidget);
      await tester.drag(strip, const Offset(-350, 0));
      await tester.pumpAndSettle();
      expect(find.text('Offices').hitTestable(), findsOneWidget);
      final bloc = tester.element(strip).read<HomeStatisticsBloc>();
      fixture.items = [];
      bloc.add(HomeStatisticsRequested());
      await tester.pumpAndSettle();
      expect(strip, findsNothing);
      expect(find.text('15 yrs'), findsNothing);
    },
  );
  testWidgets('Arabic labels and custom CMS text retain server values', (
    tester,
  ) async {
    final fixture = CmsFixture()
      ..items = const [
        (label: 'Countries', value: '91+'),
        (label: 'مكاتب', value: '7'),
      ];
    await pumpAuthApp(
      tester,
      route: const HomeRoute(),
      language: LanguageEnum.arabic,
      afterInjection: fixture.install,
    );
    expect(find.text('الدول'), findsOneWidget);
    expect(find.text('91+'), findsOneWidget);
    expect(find.text('مكاتب'), findsOneWidget);
    expect(find.text('40+'), findsNothing);
  });
}
