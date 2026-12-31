import 'dart:async';
import 'package:dartz/dartz.dart' hide State;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/features/account/domain/entities/account_overview.dart';
import 'package:one11_group/features/account/domain/repositories/account_repository.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/features/suggestion/domain/entities/suggestion.dart';
import 'package:one11_group/features/suggestion/domain/repositories/suggestion_repository.dart';
import 'package:one11_group/features/suggestion/presentation/widgets/suggestion_sheet.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/suggestion_fixture.dart';
import '../integration_test/fixtures/account_fixture.dart';
import '../integration_test/fixtures/content_backend_fixture.dart';
import 'helpers/auth_harness.dart';

class _SlowProfile extends AccountDesignFixture {
  final ready = Completer<void>();
  @override
  Future<Either<Failure, AccountOverview>> getOverview({
    bool reuseRecent = false,
  }) async {
    await ready.future;
    return super.getOverview();
  }
}

class _DelayedSuggestion extends SuggestionFixture {
  final response = Completer<Either<Failure, Unit>>();
  @override
  Future<Either<Failure, Unit>> send(Suggestion suggestion) {
    sends++;
    last = suggestion;
    return response.future;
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
  Future<SuggestionFixture> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    SuggestionFixture? fixture,
    bool account = false,
    AccountDesignFixture? profile,
    ContentFixtureAdapter? http,
    bool signedIn = false,
  }) async {
    final repo = fixture ?? SuggestionFixture();
    await pumpAuthApp(
      tester,
      route: HomeRoute(children: account ? [const AccountRoute()] : null),
      language: language,
      theme: theme,
      afterInjection: () async {
        if (http != null) getIt<Dio>().httpClientAdapter = http;
        await getIt.unregister<SuggestionRepository>();
        getIt.registerSingleton<SuggestionRepository>(repo);
        if (profile != null) {
          await getIt.unregister<AccountRepository>();
          getIt.registerSingleton<AccountRepository>(profile);
        }
        if (signedIn) {
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'fixture'),
          );
        }
      },
    );
    final button = find.byKey(
      ValueKey(account ? 'account-row-suggestion' : 'home-suggestion'),
    );
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    for (
      var attempt = 0;
      button.evaluate().isEmpty && attempt < 30;
      attempt++
    ) {
      scroll.position.jumpTo(
        (scroll.position.pixels + 300).clamp(
          0,
          scroll.position.maxScrollExtent,
        ),
      );
      await tester.pump();
    }
    await Scrollable.ensureVisible(tester.element(button), alignment: 0);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    return repo;
  }

  Finder field(String name) => find.descendant(
    of: find.byKey(ValueKey(name)),
    matching: find.byType(EditableText),
  );
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, {String mobile = ''}) async {
    for (final entry in {
      'suggestion-name': '  Designer  ',
      'suggestion-email': ' designer@example.com ',
      'suggestion-mobile': mobile,
      'suggestion-message': '  Please add search filters.  ',
    }.entries) {
      await reveal(tester, field(entry.key));
      await tester.enterText(field(entry.key), entry.value);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  Future<void> send(WidgetTester tester) async {
    final button = find.byKey(const ValueKey('suggestion-send'));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  String value(WidgetTester tester, String key) =>
      tester.widget<EditableText>(field('suggestion-$key')).controller.text;

  for (final account in [false, true]) {
    testWidgets(
      'Signed-in suggestion prefills editable contacts from ${account ? "Account" : "Home"}',
      (tester) async {
        final profile = AccountDesignFixture();
        final repo = await open(
          tester,
          profile: profile,
          signedIn: true,
          account: account,
        );
        expect(profile.loads, 1);
        expect(profile.detailsLoads, 0);
        expect(value(tester, 'name'), 'Angel');
        expect(value(tester, 'email'), 'angel@example.com');
        expect(value(tester, 'mobile'), '+971501234567');
        expect(value(tester, 'message'), isEmpty);
        expect(repo.sends, 0);
        await tester.enterText(field('suggestion-name'), 'New name');
        await tester.enterText(field('suggestion-message'), 'A suggestion');
        await send(tester);
        expect(repo.last?.firstName, 'New name');
        expect(repo.last?.mobile, '+971501234567');
        expect(profile.detailsSaves, 0);
      },
    );
  }
  testWidgets('Guest suggestion never reads personal details', (tester) async {
    final profile = AccountDesignFixture();
    await open(tester, profile: profile);
    expect(profile.detailsLoads, 0);
    expect(profile.loads, 0);
    for (final key in ['name', 'email', 'mobile']) {
      expect(value(tester, key), isEmpty);
    }
  });
  testWidgets(
    'A slow profile preserves edits and intentionally cleared fields',
    (tester) async {
      final profile = _SlowProfile();
      await open(tester, profile: profile, signedIn: true);
      await tester.enterText(field('suggestion-name'), 'Already typed');
      await tester.enterText(field('suggestion-mobile'), '123');
      await tester.enterText(field('suggestion-mobile'), '');
      profile.ready.complete();
      await tester.pumpAndSettle();
      expect(value(tester, 'name'), 'Already typed');
      expect(value(tester, 'mobile'), isEmpty);
      expect(value(tester, 'email'), 'angel@example.com');
    },
  );
  testWidgets('Profile failure still allows a manual suggestion', (
    tester,
  ) async {
    final profile = AccountDesignFixture()..loadFailure = const CacheFailure();
    final repo = await open(tester, profile: profile, signedIn: true);
    expect(value(tester, 'email'), isEmpty);
    expect(
      find.byKey(const ValueKey('suggestion-contact-retry')),
      findsOneWidget,
    );
    await fill(tester);
    await send(tester);
    expect(repo.sends, 1);
  });
  for (final account in [true, false]) {
    testWidgets(
      'Real profile parser fills all contacts with an unlisted calling code (Account=$account)',
      (tester) async {
        final http = ContentFixtureAdapter()
          ..handler = (_) async => ContentFixtureAdapter.json({
            'message': '',
            'data': {
              'id': 123,
              'name': 'Test Name',
              'lastName': 'Client',
              'email': 'profile@example.com',
              'areaCode': 962,
              'mobile': '0791234567',
            },
          });
        final repo = await open(
          tester,
          signedIn: true,
          account: account,
          http: http,
        );
        expect(value(tester, 'name'), 'Test Name');
        expect(value(tester, 'email'), 'profile@example.com');
        expect(value(tester, 'mobile'), '+962791234567');
        expect(value(tester, 'message'), isEmpty);
        expect(
          http.requests.where((r) => r.uri.path == '/api/profile'),
          hasLength(1),
        );
        expect(repo.sends, 0);
      },
    );
  }
  testWidgets('Retry fills saved fields without overwriting typed feedback', (
    tester,
  ) async {
    final profile = AccountDesignFixture()..loadFailure = const CacheFailure();
    await open(tester, profile: profile, signedIn: true);
    await tester.enterText(field('suggestion-message'), 'My idea');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    profile.loadFailure = null;
    final retry = find.byKey(const ValueKey('suggestion-contact-retry'));
    await reveal(tester, retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(value(tester, 'name'), 'Angel');
    expect(value(tester, 'message'), 'My idea');
    expect(retry, findsNothing);
  });
  testWidgets('Signing out dismisses a populated suggestion', (tester) async {
    final repo = await open(
      tester,
      profile: AccountDesignFixture(),
      signedIn: true,
    );
    await getIt<AuthBloc>().signOut();
    await tester.pumpAndSettle();
    expect(find.byType(SuggestionSheet), findsNothing);
    expect(repo.sends, 0);
  });

  testWidgets('Arabic contact fields keep RTL layout and LTR values', (
    tester,
  ) async {
    await open(tester, language: LanguageEnum.arabic);
    for (final key in ['suggestion-email', 'suggestion-mobile']) {
      final input = field(key);
      expect(
        Directionality.of(
          tester.element(
            find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(InputDecorator),
            ),
          ),
        ),
        TextDirection.rtl,
      );
      expect(
        tester.widget<EditableText>(input).textDirection,
        TextDirection.ltr,
      );
      expect(tester.widget<EditableText>(input).textAlign, TextAlign.right);
    }
  });

  for (final size in [
    const Size(280, 653),
    const Size(320, 568),
    const Size(393, 852),
    const Size(568, 320),
    const Size(768, 1024),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 2.0, 3.0]) {
          testWidgets('Suggestion fits $size $language $theme text=$scale', (
            tester,
          ) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = size;
            tester.view.viewPadding = const FakeViewPadding(
              top: 24,
              bottom: 24,
            );
            tester.view.padding = const FakeViewPadding(top: 24, bottom: 24);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.resetDevicePixelRatio();
              tester.view.resetPhysicalSize();
              tester.view.resetViewPadding();
              tester.view.resetPadding();
              tester.platformDispatcher.clearTextScaleFactorTestValue();
            });
            await open(tester, language: language, theme: theme);
            expect(find.byType(SuggestionSheet), findsOneWidget);
            expect(tester.takeException(), isNull);
            final button = find.byKey(const ValueKey('suggestion-send'));
            await reveal(tester, button);
            expect(button.hitTestable(), findsOneWidget);
            final rect = tester.getRect(button);
            expect(rect.left, greaterThanOrEqualTo(0));
            expect(rect.right, lessThanOrEqualTo(size.width));
            expect(rect.bottom, lessThanOrEqualTo(size.height - 24));
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets('empty and invalid inputs do not send', (tester) async {
    final repo = await open(tester);
    await send(tester);
    expect(repo.sends, 0);
    await fill(tester, mobile: 'invalid');
    await tester.enterText(field('suggestion-email'), 'wrong');
    await send(tester);
    expect(repo.sends, 0);
    expect(find.byType(SuggestionSheet), findsOneWidget);
  });
  testWidgets(
    'optional phone and trimmed input reach repository only on Send',
    (tester) async {
      final repo = await open(tester);
      await fill(tester);
      expect(repo.sends, 0);
      await send(tester);
      expect(repo.sends, 1);
      expect(repo.last!.firstName, 'Designer');
      expect(repo.last!.email, 'designer@example.com');
      expect(repo.last!.mobile, isNull);
      expect(repo.last!.message, 'Please add search filters.');
      expect(find.byType(SuggestionSheet), findsNothing);
      expect(
        find.text('Thank you. Your suggestion has been sent.'),
        findsOneWidget,
      );
    },
  );
  testWidgets('Arabic mobile digits preserve international phone formatting', (
    tester,
  ) async {
    final repo = await open(tester, language: LanguageEnum.arabic);
    await fill(tester, mobile: '+٩٧١ ۵۰ ١٢٣ ٤٥٦٧');
    await send(tester);
    expect(repo.sends, 1);
    expect(repo.last!.mobile, '+971 50 123 4567');
  });

  testWidgets('failure stays visible in modal and preserves input for retry', (
    tester,
  ) async {
    final repo = await open(tester);
    repo.failure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await fill(tester, mobile: '+971 50 123 4567');
    await send(tester);
    expect(repo.sends, 1);
    expect(find.byType(SuggestionSheet), findsOneWidget);
    expect(
      find.text('The request timed out. Please try again.'),
      findsOneWidget,
    );
    expect(
      tester.widget<EditableText>(field('suggestion-message')).controller.text,
      'Please add search filters.',
    );
    repo.failure = null;
    await send(tester);
    expect(repo.sends, 2);
    expect(repo.last!.mobile, '+971 50 123 4567');
    expect(find.byType(SuggestionSheet), findsNothing);
  });
  testWidgets('duplicate submit blocked; dismiss ignores late result', (
    tester,
  ) async {
    final repo = _DelayedSuggestion();
    await open(tester, fixture: repo);
    await fill(tester);
    final button = find.byKey(const ValueKey('suggestion-send'));
    await reveal(tester, button);
    final callback = tester.widget<BaseElevatedButton>(button).onPressed!;
    callback();
    callback();
    await tester.pump();
    expect(repo.sends, 1);
    final close = find.byKey(const ValueKey('suggestion-close'));
    await Scrollable.ensureVisible(tester.element(close), alignment: 0.5);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(close);
    await tester.pumpAndSettle();
    repo.response.complete(const Right(unit));
    await tester.pumpAndSettle();
    expect(find.byType(SuggestionSheet), findsNothing);
    expect(tester.takeException(), isNull);
    expect(
      find.text('Thank you. Your suggestion has been sent.'),
      findsNothing,
    );
  });
  testWidgets('guest Account entry opens the same public suggestion form', (
    tester,
  ) async {
    final repo = await open(tester, account: true);
    expect(find.byType(SuggestionSheet), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('suggestion-close')));
    await tester.pumpAndSettle();
    expect(repo.sends, 0);
    expect(find.byType(SuggestionSheet), findsNothing);
  });
  testWidgets('keyboard keeps the send action reachable', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(() {
      tester.view.resetDevicePixelRatio();
      tester.view.resetPhysicalSize();
      tester.view.resetViewInsets();
    });
    await open(tester);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('suggestion-send'));
    await reveal(tester, button);
    expect(button.hitTestable(), findsOneWidget);
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });
}
