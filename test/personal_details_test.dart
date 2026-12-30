import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/core/presentation/widgets/buttons/base_elevated_button.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/core/utils/media_picker_utils.dart';
import 'package:one11_group/features/account/data/services/profile_photo_picker.dart';
import 'package:one11_group/features/account/domain/entities/personal_details.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';
import 'package:one11_group/features/account/domain/repositories/account_repository.dart';
import 'package:one11_group/features/account/presentation/screens/personal_details_screen.dart';
import 'package:one11_group/features/account/presentation/widgets/personal_details_form.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/account_fixture.dart';
import 'helpers/auth_harness.dart';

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

class _DelayedSave extends AccountDesignFixture {
  final response = Completer<Either<Failure, PersonalDetails>>();
  @override
  Future<Either<Failure, PersonalDetails>> savePersonalDetails(
    PersonalDetails details, {
    ProfilePhotoUpload? photo,
  }) {
    detailsSaves++;
    lastSaved = details;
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
  Future<(GlobalKey, AccountDesignFixture)> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    AccountDesignFixture? repository,
    bool guest = false,
  }) async {
    final fixture = repository ?? AccountDesignFixture();
    final key = await pumpAuthApp(
      tester,
      route: const PersonalDetailsRoute(),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<AccountRepository>();
        getIt.registerSingleton<AccountRepository>(fixture);
        if (!guest) {
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'details-widget-test'),
          );
        }
      },
    );
    if (!guest) {
      await tester.runAsync(
        () => precacheImage(
          Assets.icons.png.account.avatar.provider(),
          tester.element(find.byType(PersonalDetailsScreen)),
        ),
      );
      await tester.pumpAndSettle();
    }
    return (key, fixture);
  }

  Finder field(String key) => find.descendant(
    of: find.byKey(ValueKey(key)),
    matching: find.byType(EditableText),
  );
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        250,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('account-editor-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.3);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Personal details opens the shared deletion sheet and cancels without leaving the form',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final (preview, _) = await open(tester);
      final delete = find.byKey(const ValueKey('details-delete-account'));
      await reveal(tester, delete);
      await tester.tap(delete);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('account-confirm-delete')),
            )
            .onPressed,
        isNull,
      );
      Future<void> captureSheet(String name) async {
        if (!const bool.fromEnvironment('SAVE_DETAILS_PREVIEWS')) return;
        await tester.runAsync(() async {
          final boundary =
              preview.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage();
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('tmp/personal-details-review/$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      await captureSheet('delete');
      await tester.tap(find.byKey(const ValueKey('account-delete-consent')));
      await tester.pumpAndSettle();
      final yes = tester.widget<FilledButton>(
        find.byKey(const ValueKey('account-confirm-delete')),
      );
      expect(yes.onPressed, isNotNull);
      expect(yes.style!.backgroundColor!.resolve({}), const Color(0xFFE5484D));
      expect(yes.style!.foregroundColor!.resolve({}), Colors.white);
      final close = tester.widget<TextButton>(
        find.byKey(const ValueKey('account-delete-cancel')),
      );
      expect(close.style!.side!.resolve({})!.color, const Color(0xFFD9D9DB));
      await captureSheet('delete-confirmed');
      await tester.tap(find.byKey(const ValueKey('account-delete-cancel')));
      await tester.pumpAndSettle();
      expect(delete, findsOneWidget);
      expect(preview.currentContext, isNotNull);
      expect(getIt<AuthBloc>().state, AuthStatus.authenticated);
    },
  );
  Future<void> save(WidgetTester tester) async {
    if (find.byType(SnackBar).evaluate().isNotEmpty) {
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('details-save'));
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
          testWidgets(
            'Personal details fits $size ${language.code} $theme text=$scale',
            (tester) async {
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
              final result = await open(
                tester,
                language: language,
                theme: theme,
              );
              expect(find.byType(PersonalDetailsForm), findsOneWidget);
              expect(tester.takeException(), isNull);
              final button = find.byKey(const ValueKey('details-save'));
              await reveal(tester, button);
              expect(button.hitTestable(), findsOneWidget);
              final rect = tester.getRect(button);
              expect(rect.left, greaterThanOrEqualTo(0));
              expect(rect.right, lessThanOrEqualTo(size.width));
              expect(rect.bottom, lessThanOrEqualTo(size.height - 24));
              expect(tester.takeException(), isNull);
              if (const bool.fromEnvironment('SAVE_DETAILS_PREVIEWS') &&
                  size == const Size(393, 852) &&
                  scale == 1) {
                await tester.runAsync(() async {
                  final boundary =
                      result.$1.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary;
                  final image = await boundary.toImage();
                  final bytes = await image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  final file = File(
                    'tmp/personal-details-review/${language.code}-${theme.name}.png',
                  );
                  await file.parent.create(recursive: true);
                  await file.writeAsBytes(bytes!.buffer.asUint8List());
                  image.dispose();
                });
              }
            },
          );
        }
      }
    }
  }

  testWidgets('birthday shows the saved date and opens year selection', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('27 Oct 1980'), findsOneWidget);
    final date = find.byKey(const ValueKey('details-birth-date'));
    await reveal(tester, date);
    await tester.tap(date);
    await tester.pumpAndSettle();
    expect(find.byType(YearPicker), findsOneWidget);
    await tester.tap(
      find.text(
        MaterialLocalizations.of(
          tester.element(find.byType(YearPicker)),
        ).cancelButtonLabel,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('27 Oct 1980'), findsOneWidget);
  });
  testWidgets(
    'validation rejects blank names and invalid contacts without saving',
    (tester) async {
      final result = await open(tester);
      await tester.enterText(field('details-first-name'), '   ');
      await tester.enterText(field('details-email'), 'invalid');
      await save(tester);
      expect(result.$2.detailsSaves, 0);
      expect(find.byType(PersonalDetailsForm), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'save failure keeps edits; success sends trimmed and normalized values',
    (tester) async {
      final result = await open(tester);
      result.$2.saveDetailsFailure = const ServerFailure(
        errorCode: ServerErrorCode.timeout,
      );
      await tester.enterText(field('details-first-name'), '  Updated  ');
      await save(tester);
      expect(result.$2.detailsSaves, 1);
      expect(
        tester
            .widget<EditableText>(field('details-first-name'))
            .controller
            .text,
        'Updated',
      );
      expect(find.byType(SnackBar), findsOneWidget);
      result.$2.saveDetailsFailure = null;
      await save(tester);
      expect(result.$2.lastSaved!.firstName, 'Updated');
      expect(result.$2.lastSaved!.nationalNumber, '501234567');
      expect(find.byType(PersonalDetailsScreen), findsNothing);
    },
  );
  testWidgets(
    'Arabic contact editing keeps email LTR and normalizes phone digits',
    (tester) async {
      final result = await open(tester, language: LanguageEnum.arabic);
      final email = field('details-email');
      await reveal(tester, email);
      expect(
        tester.widget<EditableText>(email).textDirection,
        TextDirection.ltr,
      );
      expect(tester.widget<EditableText>(email).textAlign, TextAlign.left);
      await tester.enterText(email, 'name+tag@example.com');
      final phone = field('details-phone');
      await reveal(tester, phone);
      await tester.enterText(phone, '٥٠ ۱۲۳ ٤٥٦٧');
      expect(tester.widget<EditableText>(phone).controller.text, '50 123 4567');
      await save(tester);
      expect(result.$2.lastSaved!.nationalNumber, '501234567');
      expect(result.$2.lastSaved!.email, 'name+tag@example.com');
    },
  );

  testWidgets('profile load failure supports retry', (tester) async {
    final fixture = AccountDesignFixture()
      ..detailsFailure = const ServerFailure(
        errorCode: ServerErrorCode.timeout,
      );
    await open(tester, repository: fixture);
    expect(find.byType(BaseErrorWidget), findsOneWidget);
    fixture.detailsFailure = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.byType(PersonalDetailsForm), findsOneWidget);
    expect(fixture.detailsLoads, 2);
  });
  testWidgets(
    'duplicate save is blocked and a response after Back is ignored',
    (tester) async {
      final fixture = _DelayedSave();
      await open(tester, repository: fixture);
      await reveal(tester, find.byKey(const ValueKey('details-save')));
      final callback = tester
          .widget<BaseElevatedButton>(
            find.byKey(const ValueKey('details-save')),
          )
          .onPressed!;
      callback();
      callback();
      await tester.pump();
      expect(fixture.detailsSaves, 1);
      await getIt<AppRouter>().maybePopTop();
      await tester.pumpAndSettle();
      fixture.response.complete(Right(fixture.personalDetails));
      await tester.pumpAndSettle();
      expect(find.byType(PersonalDetailsScreen), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('unauthenticated direct navigation cannot reveal profile data', (
    tester,
  ) async {
    final result = await open(tester, guest: true);
    expect(find.byType(PersonalDetailsScreen), findsNothing);
    expect(result.$2.detailsLoads, 0);
  });
  testWidgets(
    'photo cancel keeps the avatar, invalid photo is rejected, valid photo is sent on Save',
    (tester) async {
      final result = await open(tester);
      final picker = _PhotoPicker(getIt<MediaPickerUtils>());
      await getIt.unregister<ProfilePhotoPicker>();
      getIt.registerSingleton<ProfilePhotoPicker>(picker);
      final button = find.byKey(const ValueKey('details-change-photo'));
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(result.$2.lastPhoto, isNull);
      picker.error = const ProfilePhotoException(ProfilePhotoError.tooLarge);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Choose an image up to 5 MB.'), findsOneWidget);
      picker.error = null;
      final bytes = await rootBundle.load(Assets.icons.png.account.avatar.path);
      picker.result = ProfilePhotoUpload(
        name: 'avatar.jpg',
        bytes: bytes.buffer.asUint8List(),
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
      await save(tester);
      expect(result.$2.lastPhoto!.name, 'avatar.jpg');
    },
  );
  testWidgets('profile server validation maps to email and clears on edit', (
    tester,
  ) async {
    final result = await open(tester);
    result.$2.saveDetailsFailure = const ServerFailure(
      errorCode: ServerErrorCode.wrongInput,
      statusCode: 422,
      fieldErrors: {
        'email': ['Email is already used.'],
      },
    );
    await save(tester);
    expect(find.text('Email is already used.'), findsOneWidget);
    result.$2.saveDetailsFailure = null;
    await tester.enterText(field('details-email'), 'new@example.com');
    await save(tester);
    expect(result.$2.lastSaved!.email, 'new@example.com');
    expect(find.byType(PersonalDetailsScreen), findsNothing);
  });
}
