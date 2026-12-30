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
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/core/utils/media_picker_utils.dart';
import 'package:one11_group/features/account/data/services/profile_photo_picker.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';
import 'package:one11_group/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:one11_group/features/community/domain/entities/community_setup.dart';
import 'package:one11_group/features/community/domain/repositories/community_repository.dart';
import 'package:one11_group/features/community/presentation/widgets/community_sheet.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/community_fixture.dart';
import '../integration_test/fixtures/account_fixture.dart';
import 'helpers/auth_harness.dart';

class _DelayedCommunity extends CommunityFixture {
  final response = Completer<Either<Failure, Unit>>();
  @override
  Future<Either<Failure, Unit>> join(
    CommunityMembershipInput input, {
    ProfilePhotoUpload? photo,
  }) {
    joins++;
    return response.future;
  }
}

class _PhotoPicker extends ProfilePhotoPicker {
  _PhotoPicker(super.media);
  ProfilePhotoUpload? result;
  ProfilePhotoException? error;
  @override
  Future<ProfilePhotoUpload?> pick() async {
    if (error != null) throw error!;
    return result;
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
  Future<CommunityFixture> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    CommunityFixture? fixture,
    bool guest = false,
    bool account = false,
  }) async {
    final repo = fixture ?? CommunityFixture();
    await pumpAuthApp(
      tester,
      route: HomeRoute(children: account ? [const AccountRoute()] : null),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<CommunityRepository>();
        getIt.registerSingleton<CommunityRepository>(repo);
        if (!guest) {
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'community-test'),
          );
        }
        if (account) await AccountDesignFixture.install();
      },
    );
    final button = find.byKey(
      ValueKey(account ? 'account-row-community' : 'home-nearby'),
    );
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    for (var i = 0; button.evaluate().isEmpty && i < 30; i++) {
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
    if (!guest) {
      await tester.runAsync(
        () => precacheImage(
          Assets.icons.png.account.avatar.provider(),
          tester.element(find.byType(CommunitySheet)),
        ),
      );
      await tester.pumpAndSettle();
    }
    return repo;
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  Future<void> join(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('community-join'));
    await reveal(tester, button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  Finder occupation() => find.descendant(
    of: find.byKey(const ValueKey('community-occupation')),
    matching: find.byType(EditableText),
  );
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
          testWidgets('Community fits $size $language $theme text=$scale', (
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
            expect(find.byType(CommunitySheet), findsOneWidget);
            expect(tester.takeException(), isNull);
            final button = find.byKey(const ValueKey('community-join'));
            await reveal(tester, button);
            expect(button.hitTestable(), findsOneWidget);
            expect(
              tester.getRect(button).bottom,
              lessThanOrEqualTo(size.height - 24),
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets('guests sign in without loading private profile', (tester) async {
    final repo = await open(tester, guest: true);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(find.byType(CommunitySheet), findsNothing);
    expect(repo.loads, 0);
    expect(find.text('Angel Test'), findsNothing);
  });
  testWidgets(
    'Account shows the profile behind Join and restores the tapped row',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await open(tester, account: true);
      final profile = tester.getRect(
        find.byKey(const ValueKey('account-profile-card')),
      );
      expect(profile.top, greaterThanOrEqualTo(0));
      expect(
        profile.bottom,
        lessThan(tester.getTopLeft(find.byType(CommunitySheet)).dy),
      );
      await tester.tap(find.byKey(const ValueKey('community-close')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('account-row-community')).hitTestable(),
        findsOneWidget,
      );
    },
  );
  testWidgets('selectors update payload; joining trims optional occupation', (
    tester,
  ) async {
    final repo = await open(tester, account: true);
    for (final pair in {
      'community-nationality': 'ca',
      'community-location': 'abudhabi',
    }.entries) {
      final selector = find.byKey(ValueKey(pair.key));
      await reveal(tester, selector);
      await tester.tap(selector);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('community-choice-${pair.value}')));
      await tester.pumpAndSettle();
    }
    await reveal(tester, occupation());
    await tester.enterText(occupation(), '  Designer  ');
    await join(tester);
    expect(repo.last!.nationalityId, 'ca');
    expect(repo.last!.communityId, 'abudhabi');
    expect(repo.last!.occupation, 'Designer');
    expect(find.byType(CommunitySheet), findsNothing);
    expect(find.text('You have joined the community.'), findsOneWidget);
  });
  testWidgets('missing selections never join; occupation is optional', (
    tester,
  ) async {
    final repo = CommunityFixture();
    repo.setup = CommunitySetup(
      name: 'Member',
      mobile: '',
      nationalities: repo.setup.nationalities,
      communities: repo.setup.communities,
    );
    await open(tester, fixture: repo);
    await join(tester);
    expect(repo.joins, 0);
    expect(find.text('Choose a nationality and a community.'), findsOneWidget);
    for (final pair in {
      'community-nationality': 'ae',
      'community-location': 'dubai',
    }.entries) {
      final selector = find.byKey(ValueKey(pair.key));
      await reveal(tester, selector);
      await tester.tap(selector);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('community-choice-${pair.value}')));
      await tester.pumpAndSettle();
    }
    await join(tester);
    expect(repo.joins, 1);
    expect(repo.last!.occupation, isNull);
  });
  testWidgets('load failure retries and join failure preserves edits', (
    tester,
  ) async {
    final repo = CommunityFixture()
      ..loadFailure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await open(tester, fixture: repo);
    repo.loadFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(repo.loads, 2);
    await reveal(tester, occupation());
    await tester.enterText(occupation(), 'Designer');
    repo.joinFailure = const ServerFailure(errorCode: ServerErrorCode.timeout);
    await join(tester);
    expect(repo.joins, 1);
    expect(
      find.text('The request timed out. Please try again.'),
      findsOneWidget,
    );
    expect(
      tester.widget<EditableText>(occupation()).controller.text,
      'Designer',
    );
    repo.joinFailure = null;
    await join(tester);
    expect(repo.joins, 2);
  });
  testWidgets('Later closes without joining', (tester) async {
    final repo = await open(tester);
    final later = find.byKey(const ValueKey('community-later'));
    await reveal(tester, later);
    await tester.tap(later);
    await tester.pumpAndSettle();
    expect(repo.joins, 0);
    expect(find.byType(CommunitySheet), findsNothing);
  });
  testWidgets('duplicate joins blocked and late result after closing ignored', (
    tester,
  ) async {
    final repo = _DelayedCommunity();
    await open(tester, fixture: repo);
    final button = find.byKey(const ValueKey('community-join'));
    await reveal(tester, button);
    final callback = tester.widget<BaseElevatedButton>(button).onPressed!;
    callback();
    callback();
    await tester.pump();
    expect(repo.joins, 1);
    final close = find.byKey(const ValueKey('community-close'));
    await Scrollable.ensureVisible(tester.element(close));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(close);
    await tester.pumpAndSettle();
    repo.response.complete(const Right(unit));
    await tester.pumpAndSettle();
    expect(find.byType(CommunitySheet), findsNothing);
    expect(find.text('You have joined the community.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('sign out closes the private modal', (tester) async {
    await open(tester);
    await getIt<AuthBloc>().signOut();
    await tester.pumpAndSettle();
    expect(find.byType(CommunitySheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('photo cancel, validation and upload are handled', (
    tester,
  ) async {
    final repo = await open(tester);
    final picker = _PhotoPicker(getIt<MediaPickerUtils>());
    await getIt.unregister<ProfilePhotoPicker>();
    getIt.registerSingleton<ProfilePhotoPicker>(picker);
    final change = find.byKey(const ValueKey('community-change-photo'));
    await tester.tap(change);
    await tester.pumpAndSettle();
    expect(repo.lastPhoto, isNull);
    picker.error = const ProfilePhotoException(ProfilePhotoError.tooLarge);
    await tester.tap(change);
    await tester.pumpAndSettle();
    expect(find.text('Choose an image up to 5 MB.'), findsOneWidget);
    picker.error = null;
    final bytes = await rootBundle.load(Assets.icons.png.account.avatar.path);
    picker.result = ProfilePhotoUpload(
      name: 'avatar.jpg',
      bytes: bytes.buffer.asUint8List(),
    );
    await tester.tap(change);
    await tester.pumpAndSettle();
    await join(tester);
    expect(repo.lastPhoto!.name, 'avatar.jpg');
  });
  testWidgets('keyboard leaves Join reachable', (tester) async {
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
    final button = find.byKey(const ValueKey('community-join'));
    await reveal(tester, button);
    expect(button.hitTestable(), findsOneWidget);
    expect(tester.getRect(button).bottom, lessThanOrEqualTo(288));
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'changing nationality preserves edited occupation; reselecting it retains community',
    (tester) async {
      final repo = await open(tester);
      await reveal(tester, occupation());
      await tester.enterText(occupation(), 'Designer');
      await reveal(tester, find.byKey(const ValueKey('community-nationality')));
      await tester.tap(find.byKey(const ValueKey('community-nationality')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('community-choice-ca')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<EditableText>(occupation()).controller.text,
        'Designer',
      );
      await tester.tap(find.byKey(const ValueKey('community-nationality')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('community-choice-ca')));
      await tester.pumpAndSettle();
      await join(tester);
      expect(repo.last!.occupation, 'Designer');
      expect(repo.last!.communityId, 'dubai');
    },
  );
}
