import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/core/utils/ext/build_context_ext.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/features/auth/presentation/screens/sign_in_screen.dart';
import '../integration_test/fixtures/home_reference_fixture.dart';
import '../integration_test/fixtures/home_backend_fixture.dart';
import '../integration_test/fixtures/support_fixture.dart';
import 'package:one11_group/features/account/domain/entities/account_overview.dart';
import 'helpers/auth_harness.dart';

void main() {
  setUpAll(loadAuthFonts);
  late HomeReferenceFixture fixture;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() async {
    await resetInjection();
    fixture.close();
  });
  Future<void> open(
    WidgetTester tester, {
    bool authenticated = true,
    bool failMembership = false,
    Set<String> roles = const {'Client'},
    Set<int> joined = const {},
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
  }) async {
    await pumpAuthApp(
      tester,
      route: const HomeRoute(),
      language: language,
      theme: theme,
      afterInjection: () async {
        fixture = await HomeReferenceFixture.install(
          authenticated: authenticated,
          roles: roles,
          joinedIds: joined,
        );
        if (failMembership) {
          fixture.content.handler = (request) async =>
              HomeFixtureAdapter.json({'message': 'Unavailable'}, status: 503);
        }
      },
    );
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    if (target.evaluate().isEmpty) {
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'membership failure offers retry and Home refresh updates membership',
    (tester) async {
      await open(tester, joined: {3}, failMembership: true);
      final scroll = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      scroll.position.jumpTo(scroll.position.maxScrollExtent);
      await tester.pumpAndSettle();
      expect(find.text('Join the community'), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      fixture.content.handler = null;
      await tap(tester, 'home-community-retry');
      expect(find.text('Open community'), findsOneWidget);
      expect(find.byKey(const ValueKey('community-browser-3')), findsNothing);
      expect(find.byKey(const ValueKey('community-sheet')), findsNothing);
      fixture.content.joinedCommunityIds = {};
      final requests = fixture.home.requests.length;
      final refresh = tester
          .widget<RefreshIndicator>(find.byType(RefreshIndicator).first)
          .onRefresh();
      await tester.pumpAndSettle();
      await refresh;
      await tester.pumpAndSettle();
      expect(fixture.home.requests.length, requests + 1);
      expect(find.text('Open community'), findsNothing);
      expect(find.byKey(const ValueKey('home-nearby')), findsOneWidget);
      expect(find.text('Join the community'), findsWidgets);
    },
  );

  testWidgets(
    'Quick Access reloads assigned services on login and clears them on logout',
    (tester) async {
      await open(tester, authenticated: false);
      final assigned = find.byKey(const ValueKey('home-service-api-777'));
      final public = find.byKey(const ValueKey('home-service-citizenship'));
      expect(assigned, findsNothing);
      expect(public, findsOneWidget);
      fixture.home.handler = (request) async {
        final signed =
            request.headers['Authorization'] == 'Bearer assignment-fixture';
        return HomeFixtureAdapter.json({
          'services': [
            if (signed)
              HomeFixtureAdapter.service(
                777,
                'assigned-service',
                'Assigned service',
                'خدمة خاصة',
              )
            else
              HomeFixtureAdapter.cards.first,
            ...HomeFixtureAdapter.cards.skip(1),
          ],
        });
      };
      await fixture.session.auth.signIn(
        const SessionTokens(accessToken: 'assignment-fixture'),
      );
      await tester.pumpAndSettle();
      expect(fixture.home.requests.last.queryParameters, {
        'quick_access': 1,
        'limit': 4,
        'fresh': 1,
      });
      expect(assigned, findsOneWidget);
      expect(public, findsNothing);
      await fixture.session.auth.signOut();
      await tester.pumpAndSettle();
      expect(fixture.home.requests.last.headers['Authorization'], isNull);
      expect(assigned, findsNothing);
      expect(public, findsOneWidget);
    },
  );

  testWidgets(
    'guest sees sign-in and the original Home statistics before opening community',
    (tester) async {
      await open(tester, authenticated: false);
      expect(find.byKey(const ValueKey('home-sign-in')), findsOneWidget);
      expect(find.text('12'), findsOneWidget);
      expect(find.text('Programmes'), findsOneWidget);
      expect(find.text('40+'), findsOneWidget);
      expect(find.text('Countries'), findsOneWidget);
      expect(find.text('15 yrs'), findsOneWidget);
      expect(find.text('Experience'), findsOneWidget);
      expect(fixture.content.requests, isEmpty);
      await tap(tester, 'home-nearby');
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
      expect(fixture.content.requests, isEmpty);
    },
  );
  for (final key in ['home-shortcut-calendar', 'home-shortcut-support']) {
    testWidgets('guest $key requires sign-in', (tester) async {
      await open(tester, authenticated: false);
      await tap(tester, key);
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
    });
  }
  testWidgets(
    'signed-in client has no hero sign-in and no membership opens Join form',
    (tester) async {
      await open(tester);
      expect(find.byKey(const ValueKey('home-sign-in')), findsNothing);
      await tap(tester, 'home-nearby');
      expect(find.byKey(const ValueKey('community-sheet')), findsOneWidget);
      expect(
        fixture.content.requests.any((r) => r.path == 'user-community/browse'),
        isTrue,
      );
    },
  );
  testWidgets('mounted Support rechecks roles before loading a new session', (
    tester,
  ) async {
    await open(tester);
    final support = await SupportFixture.install();
    await tap(tester, 'home-shortcut-support');
    expect(support.loads, 1);
    await fixture.session.auth.signOut();
    await tester.pumpAndSettle();
    fixture.session.account.overview = const AccountOverview(
      name: 'Staff',
      email: '',
      roles: {'HR'},
    );
    await fixture.session.auth.signIn(
      const SessionTokens(accessToken: 'denied-session'),
    );
    await tester.pumpAndSettle();
    expect(support.loads, 1);
    expect(find.byKey(const ValueKey('support-access-error')), findsOneWidget);
    expect(find.byKey(const ValueKey('support-open-ticket')), findsNothing);
    await fixture.session.auth.signOut();
    await tester.pumpAndSettle();
    fixture.session.account.overview = const AccountOverview(
      name: 'Partner',
      email: '',
      roles: {'PartnerManager'},
    );
    await fixture.session.auth.signIn(
      const SessionTokens(accessToken: 'allowed-session'),
    );
    await tester.pumpAndSettle();
    expect(support.loads, 2);
    expect(find.byKey(const ValueKey('support-access-error')), findsNothing);
    expect(tester.takeException(), isNull);
  });
  for (final allowed in [true, false]) {
    testWidgets(
      'calculator consultation checks calendar access after sign-in (allowed=$allowed)',
      (tester) async {
        await open(
          tester,
          authenticated: false,
          roles: {allowed ? 'Client' : 'CorporateOwner'},
        );
        await tap(tester, 'home-shortcut-calculator');
        for (var i = 0; i < 3; i++) {
          await tap(tester, 'calculator-continue');
        }
        await tap(tester, 'calculator-consultation');
        expect(find.byType(SignInScreen), findsOneWidget);
        await fixture.session.auth.signIn(
          const SessionTokens(accessToken: 'calculator-test-session'),
        );
        tester
            .widget<SignInScreen>(find.byType(SignInScreen))
            .onAuthenticated!();
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('appointments-screen')),
          allowed ? findsOneWidget : findsNothing,
        );
        expect(
          find.byKey(const ValueKey('calculator-consultation')),
          allowed ? findsNothing : findsOneWidget,
        );
        expect(
          fixture.content.requests.where((r) => r.method == 'POST'),
          isEmpty,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('corporate role cannot open Calendar but can open Support', (
    tester,
  ) async {
    await open(tester, roles: {'CorporateOwner'});
    await tap(tester, 'home-shortcut-calendar');
    expect(getIt<AppRouter>().current.name, HomeRoute.name);
    expect(find.byType(SnackBar), findsOneWidget);
    await tap(tester, 'home-shortcut-support');
    expect(getIt<AppRouter>().current.name, SupportRoute.name);
  });
  testWidgets(
    'Calendar bottom tab requires sign-in and resumes for an allowed role',
    (tester) async {
      await open(tester, authenticated: false);
      await tap(tester, 'home-nav-appointments');
      expect(getIt<AppRouter>().current.name, SignInRoute.name);
      await fixture.session.auth.signIn(
        const SessionTokens(accessToken: 'fixture-after-sign-in'),
      );
      tester.widget<SignInScreen>(find.byType(SignInScreen)).onAuthenticated!();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('appointments-screen')), findsOneWidget);
      expect(getIt<AppRouter>().current.name, HomeRoute.name);
      expect(tester.takeException(), isNull);
    },
  );
  for (final language in LanguageEnum.values) {
    testWidgets(
      'public News catalogue and detail use HTTP content: $language',
      (tester) async {
        await open(tester, authenticated: false, language: language);
        await tap(tester, 'home-shortcut-news');
        expect(getIt<AppRouter>().current.name, NewsRoute.name);
        expect(find.byKey(const ValueKey('news-filter-17')), findsOneWidget);
        await tap(tester, 'news-article-1');
        expect(getIt<AppRouter>().current.name, NewsArticleRoute.name);
        expect(
          find.text(
            language == LanguageEnum.english ? 'Overview' : 'تفاصيل الخبر.',
          ),
          findsOneWidget,
        );
        expect(
          fixture.content.requests.where((r) => r.path == 'news/1'),
          hasLength(1),
        );
        expect(
          fixture.content.requests.every(
            (r) => !r.headers.containsKey('Authorization'),
          ),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'Suggestion maps HTTP validation errors and submits corrected form: $language',
      (tester) async {
        await open(tester, authenticated: false, language: language);
        await tap(tester, 'home-suggestion');
        Finder field(String name) => find.descendant(
          of: find.byKey(ValueKey(name)),
          matching: find.byType(EditableText),
        );
        Future<void> enter(String name, String value) async {
          await tester.ensureVisible(field(name));
          await tester.pumpAndSettle();
          await tester.enterText(field(name), value);
        }

        await enter('suggestion-name', '  Designer  ');
        await enter('suggestion-email', 'designer@example.com');
        await enter('suggestion-mobile', '+971 50 123 4567');
        await enter('suggestion-message', '  Please add filters.  ');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        fixture.content.suggestionStatus = 422;
        await tap(tester, 'suggestion-send');
        expect(find.byKey(const ValueKey('suggestion-sheet')), findsOneWidget);
        expect(
          tester.widget<EditableText>(field('suggestion-name')).controller.text,
          'Designer',
        );
        expect(
          find.text('The email field must be a valid email address.'),
          findsWidgets,
        );
        await enter('suggestion-email', 'corrected@example.com');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        fixture.content.suggestionStatus = 201;
        await tap(tester, 'suggestion-send');
        expect(find.byKey(const ValueKey('suggestion-sheet')), findsNothing);
        final sent = fixture.content.requests
            .where((r) => r.path == 'submit-suggestion')
            .toList();
        expect(sent, hasLength(2));
        expect(sent.last.data, {
          'name': 'Designer',
          'email': 'corrected@example.com',
          'mobile': '971501234567',
          'body': 'Please add filters.',
        });
        expect(
          sent.every((r) => !r.headers.containsKey('Authorization')),
          isTrue,
        );
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets(
      'joined membership opens live community browser and clears after logout: $language',
      (tester) async {
        await open(
          tester,
          joined: {3},
          language: language,
          theme: language == LanguageEnum.arabic
              ? ThemeMode.dark
              : ThemeMode.light,
        );
        expect(find.text('See who is nearby'), findsNothing);
        await tap(tester, 'home-nearby');
        expect(getIt<AppRouter>().current.name, CommunityBrowserRoute.name);
        expect(
          find.byKey(const ValueKey('community-browser-3')),
          findsOneWidget,
        );
        expect(
          find.text(
            language == LanguageEnum.english
                ? 'UAE Community'
                : 'مجتمع الإمارات',
          ),
          findsOneWidget,
        );
        final context = tester.element(
          find.byKey(const ValueKey('community-browser-3')),
        );
        final english = language == LanguageEnum.english;
        expect(
          context.l10n.community_member_count(1),
          english ? '1 member' : 'عضو واحد',
        );
        expect(
          context.l10n.community_member_count(2),
          english ? '2 members' : 'عضوان',
        );
        expect(find.text(english ? '12 members' : '12 عضوًا'), findsOneWidget);
        expect(
          find.text(english ? 'Join another community' : 'انضم إلى مجتمع آخر'),
          findsOneWidget,
        );
        expect(
          find.byTooltip(MaterialLocalizations.of(context).backButtonTooltip),
          findsOneWidget,
        );
        await fixture.session.auth.signOut();
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('community-browser-3')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
