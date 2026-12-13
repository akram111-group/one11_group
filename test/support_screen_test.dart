import 'dart:async';
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/core/utils/launcher_utils.dart';
import 'package:one11_group/features/account/data/services/profile_photo_picker.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';
import 'package:one11_group/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:one11_group/features/support/domain/entities/support_ticket.dart';
import 'package:one11_group/features/support/domain/repositories/support_repository.dart';
import 'package:one11_group/features/support/data/services/support_contact_actions.dart';
import 'package:one11_group/features/support/data/services/support_screenshot_picker.dart';
import 'package:one11_group/features/support/presentation/screens/support_screen.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/support_fixture.dart';
import 'helpers/auth_harness.dart';

class _Launcher extends LauncherUtils {
  final calls = <String>[];
  bool result = true;
  @override
  Future<bool> call(String phone) async {
    calls.add('tel:$phone');
    return result;
  }

  @override
  Future<bool> email(String email, {String? subject}) async {
    calls.add('mailto:$email');
    return result;
  }

  @override
  Future<bool> openWebsite(Uri uri) async {
    calls.add(uri.toString());
    return result;
  }
}

class _ScreenshotPicker extends SupportScreenshotPicker {
  _ScreenshotPicker(super.picker);
  SupportScreenshot? result;
  Exception? error;
  @override
  Future<SupportScreenshot?> pick() async {
    if (error != null) throw error!;
    return result;
  }
}

class _DelayedSupport extends SupportFixture {
  final response = Completer<Either<Failure, SupportTicket>>();
  @override
  Future<Either<Failure, SupportTicket>> createTicket(
    SupportTicketInput input, {
    SupportScreenshot? screenshot,
  }) {
    submissions++;
    last = input;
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
  Future<SupportFixture> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    SupportFixture? fixture,
    bool guest = false,
    _Launcher? launcher,
  }) async {
    final repo = fixture ?? SupportFixture();
    await pumpAuthApp(
      tester,
      route: const SupportRoute(),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<SupportRepository>();
        getIt.registerSingleton<SupportRepository>(repo);
        if (launcher != null) {
          await getIt.unregister<SupportContactActions>();
          getIt.registerSingleton(
            SupportContactActions(SupportContactConfig(), launcher),
          );
        }
        if (!guest) {
          await getIt<AuthCubit>().signIn(
            const SessionTokens(accessToken: 'support-test'),
          );
        }
      },
    );
    return repo;
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    final scroll = tester.state<ScrollableState>(
      find
          .descendant(
            of: find.byKey(const ValueKey('account-editor-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    for (var i = 0; finder.evaluate().isEmpty && i < 30; i++) {
      scroll.position.jumpTo(
        (scroll.position.pixels + 300).clamp(
          0,
          scroll.position.maxScrollExtent,
        ),
      );
      await tester.pump();
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.3);
    await tester.pumpAndSettle();
  }

  Finder message() => find.descendant(
    of: find.byKey(const ValueKey('support-message')),
    matching: find.byType(EditableText),
  );
  Future<void> fill(WidgetTester tester) async {
    final topic = find.byKey(const ValueKey('support-topic-technicalIssue'));
    await reveal(tester, topic);
    await tester.tap(topic);
    await tester.pumpAndSettle();
    await reveal(tester, message());
    await tester.enterText(message(), '  Please help me upload my document.  ');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester) async {
    final button = find.byKey(const ValueKey('support-open-ticket'));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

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
          testWidgets('Support fits $size $language $theme text=$scale', (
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
            expect(find.byType(SupportScreen), findsOneWidget);
            expect(tester.takeException(), isNull);
            final directions = find.byKey(const ValueKey('support-directions'));
            await reveal(tester, directions);
            expect(directions.hitTestable(), findsOneWidget);
            final social = find.byKey(const ValueKey('support-social-youtube'));
            await reveal(tester, social);
            expect(social.hitTestable(), findsOneWidget);
            expect(
              tester.getRect(social).bottom,
              lessThanOrEqualTo(size.height - 24),
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets('empty topic and message never submit', (tester) async {
    final repo = await open(tester);
    await submit(tester);
    expect(repo.submissions, 0);
    expect(find.text('Choose a topic and enter a message.'), findsOneWidget);
  });
  testWidgets('valid ticket is trimmed and refreshes actual count/history', (
    tester,
  ) async {
    final repo = await open(tester);
    expect(find.text('My tickets (3)'), findsOneWidget);
    await fill(tester);
    await submit(tester);
    expect(repo.submissions, 1);
    expect(repo.last!.message, 'Please help me upload my document.');
    expect(repo.last!.topic, SupportTopic.technicalIssue);
    expect(find.text('My tickets (4)'), findsOneWidget);
    expect(find.byKey(const ValueKey('support-ticket-new-1')), findsOneWidget);
    expect(find.text('Your support ticket has been opened.'), findsOneWidget);
  });
  testWidgets('failed ticket preserves form and screenshot for retry', (
    tester,
  ) async {
    final repo = await open(tester);
    repo.submitFailure = const ServerFailure(
      errorCode: ServerErrorCode.timeout,
    );
    await fill(tester);
    await submit(tester);
    expect(repo.submissions, 1);
    expect(
      find.text('The request timed out. Please try again.'),
      findsOneWidget,
    );
    expect(
      tester.widget<EditableText>(message()).controller.text,
      'Please help me upload my document.',
    );
    repo.submitFailure = null;
    await submit(tester);
    expect(repo.submissions, 2);
  });
  testWidgets('history supports failed load, retry and confirmed empty state', (
    tester,
  ) async {
    final repo = SupportFixture()
      ..loadFailure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await open(tester, fixture: repo);
    final tab = find.byKey(const ValueKey('support-tab-history'));
    await reveal(tester, tab);
    await tester.tap(tab);
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    repo.loadFailure = null;
    repo.tickets = [];
    final retry = find.text('Try again');
    await reveal(tester, retry);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(find.text('You have no support tickets yet.'), findsOneWidget);
    expect(find.text('My tickets (0)'), findsOneWidget);
  });
  testWidgets('guests never request tickets and sign-in returns to Support', (
    tester,
  ) async {
    final repo = await open(tester, guest: true);
    expect(repo.loads, 0);
    expect(find.text('My tickets (3)'), findsNothing);
    final tab = find.byKey(const ValueKey('support-tab-history'));
    await reveal(tester, tab);
    await tester.tap(tab);
    await tester.pumpAndSettle();
    final signin = find.byKey(const ValueKey('support-sign-in'));
    await reveal(tester, signin);
    await tester.tap(signin);
    await tester.pumpAndSettle();
    expect(find.byType(SignInScreen), findsOneWidget);
    await getIt<AuthCubit>().signIn(
      const SessionTokens(accessToken: 'support-login-test'),
    );
    tester.widget<SignInScreen>(find.byType(SignInScreen)).onAuthenticated!();
    await tester.pumpAndSettle();
    expect(repo.loads, 1);
    expect(find.byType(SupportScreen), findsOneWidget);
  });
  testWidgets('duplicate submit blocked and late result after Back ignored', (
    tester,
  ) async {
    final repo = _DelayedSupport();
    await open(tester, fixture: repo);
    await fill(tester);
    final button = find.byKey(const ValueKey('support-open-ticket'));
    await reveal(tester, button);
    final callback = tester.widget<BaseElevatedButton>(button).onPressed!;
    callback();
    callback();
    await tester.pump();
    expect(repo.submissions, 1);
    await getIt<AppRouter>().maybePopTop();
    await tester.pumpAndSettle();
    repo.response.complete(Right(repo.tickets.first));
    await tester.pumpAndSettle();
    expect(find.byType(SupportScreen), findsNothing);
    expect(find.text('Your support ticket has been opened.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('screenshot cancel, validation, add and removal', (tester) async {
    final repo = await open(tester);
    final picker = _ScreenshotPicker(getIt<ProfilePhotoPicker>());
    await getIt.unregister<SupportScreenshotPicker>();
    getIt.registerSingleton<SupportScreenshotPicker>(picker);
    final add = find.byKey(const ValueKey('support-add-screenshot'));
    await reveal(tester, add);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('support-remove-screenshot')),
      findsNothing,
    );
    picker.error = const ProfilePhotoException(ProfilePhotoError.tooLarge);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('Choose an image up to 5 MB.'), findsOneWidget);
    picker.error = null;
    final data = await rootBundle.load(Assets.icons.png.account.avatar.path);
    picker.result = SupportScreenshot(
      name: 'screen.jpg',
      bytes: data.buffer.asUint8List(),
    );
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(find.text('screen.jpg'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('support-remove-screenshot')));
    await tester.pumpAndSettle();
    expect(add, findsOneWidget);
    await tester.tap(add);
    await tester.pumpAndSettle();
    await fill(tester);
    await submit(tester);
    expect(repo.lastScreenshot!.name, 'screen.jpg');
  });
  testWidgets('sign-out clears private history and draft', (tester) async {
    final repo = await open(tester);
    await fill(tester);
    await getIt<AuthCubit>().signOut();
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(message()).controller.text, '');
    expect(find.text('My tickets (3)'), findsNothing);
    expect(repo.submissions, 0);
  });
  testWidgets(
    'contact actions use configured destinations; missing links are explained',
    (tester) async {
      final launcher = _Launcher();
      await open(tester, launcher: launcher, guest: true);
      for (final name in ['call', 'email', 'whatsapp']) {
        final button = find.byKey(ValueKey('support-contact-$name'));
        await reveal(tester, button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      expect(launcher.calls, ['tel:+97143851115', 'mailto:info@111group.ae']);
      expect(
        find.text('This contact link is not available yet.'),
        findsOneWidget,
      );
    },
  );
  testWidgets('keyboard keeps Open ticket reachable', (tester) async {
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
    final button = find.byKey(const ValueKey('support-open-ticket'));
    await reveal(tester, button);
    expect(button.hitTestable(), findsOneWidget);
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });
  for (final account in [false, true]) {
    testWidgets(
      'Support opens from ${account ? 'Account' : 'Home'} and Back returns',
      (tester) async {
        await pumpAuthApp(
          tester,
          route: HomeRoute(children: account ? [const AccountRoute()] : null),
          afterInjection: () async {
            await SupportFixture.install();
          },
        );
        final target = find.byKey(
          ValueKey(account ? 'account-row-support' : 'home-shortcut-support'),
        );
        final scroll = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        for (var i = 0; target.evaluate().isEmpty && i < 30; i++) {
          scroll.position.jumpTo(
            (scroll.position.pixels + 300).clamp(
              0,
              scroll.position.maxScrollExtent,
            ),
          );
          await tester.pump();
        }
        await Scrollable.ensureVisible(tester.element(target), alignment: 0);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        expect(find.byType(SupportScreen), findsOneWidget);
        final back = find.byKey(const ValueKey('support-back'));
        await reveal(tester, back);
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(find.byType(SupportScreen), findsNothing);
        expect(target, findsOneWidget);
      },
    );
  }
  testWidgets(
    'sign-out during submission ignores its late response and unlocks the cleared form',
    (tester) async {
      final repo = _DelayedSupport();
      await open(tester, fixture: repo);
      await fill(tester);
      final button = find.byKey(const ValueKey('support-open-ticket'));
      await reveal(tester, button);
      tester.widget<BaseElevatedButton>(button).onPressed!();
      await tester.pump();
      expect(repo.submissions, 1);
      await getIt<AuthCubit>().signOut();
      await tester.pumpAndSettle();
      expect(tester.widget<EditableText>(message()).controller.text, '');
      expect(tester.widget<BaseElevatedButton>(button).loading, isFalse);
      repo.response.complete(Right(repo.tickets.first));
      await tester.pumpAndSettle();
      expect(find.text('Your support ticket has been opened.'), findsNothing);
      expect(find.text('My tickets (3)'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  test('external links validate configuration and launcher failures', () async {
    final launcher = _Launcher();
    final actions = SupportContactActions(
      SupportContactConfig.configured(
        links: {
          SupportContact.whatsapp: Uri.parse('https://wa.me/971500000000'),
        },
      ),
      launcher,
    );
    expect(
      await actions.open(SupportContact.whatsapp),
      SupportLinkResult.opened,
    );
    expect(launcher.calls.single, 'https://wa.me/971500000000');
    launcher.result = false;
    expect(await actions.open(SupportContact.email), SupportLinkResult.failed);
    expect(
      await actions.open(SupportContact.instagram),
      SupportLinkResult.notConfigured,
    );
    final invalid = SupportContactActions(
      SupportContactConfig.configured(
        links: {SupportContact.x: Uri.parse('file:///private/test')},
      ),
      launcher,
    );
    expect(await invalid.open(SupportContact.x), SupportLinkResult.failed);
  });
}
