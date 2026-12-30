import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:dartz/dartz.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/utils/media_picker_utils.dart';
import 'package:one11_group/features/account/domain/entities/safety_box_pin.dart';
import 'package:one11_group/features/safety_box/domain/entities/save_box_file.dart';
import 'package:one11_group/features/safety_box/domain/repositories/save_box_repository.dart';
import 'package:one11_group/features/safety_box/presentation/blocs/save_box/save_box_bloc.dart';
import 'package:one11_group/features/safety_box/presentation/widgets/save_box_file_actions.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../integration_test/fixtures/account_fixture.dart';
import 'helpers/auth_harness.dart';
import 'save_box_repository_test.dart' show TestFile;

class Repository implements SaveBoxRepository {
  int opens = 0, resets = 0, deletes = 0, locks = 0;
  bool wrong = true;
  int uploads = 0;
  bool readSuccess = false;
  int reads = 0;
  List<SaveBoxFile> files = const [
    SaveBoxFile(id: 12, path: 'user-files/101/document.pdf'),
  ];
  @override
  Future<Either<Failure, Uint8List>> download(int id) async {
    ++reads;
    if (readSuccess) return Right(Uint8List.fromList([37, 80, 68, 70, 45]));
    return const Left(ServerFailure(errorCode: ServerErrorCode.invalidData));
  }

  @override
  Future<Either<Failure, List<SaveBoxFile>>> open(SafetyBoxPin pin) async {
    ++opens;
    return wrong
        ? const Left(
            ServerFailure(
              errorCode: ServerErrorCode.invalidData,
              message: 'Invalid PIN',
            ),
          )
        : Right(files);
  }

  @override
  Future<Either<Failure, List<SaveBoxFile>>> upload(PlatformFile file) async {
    ++uploads;
    return const Right([
      SaveBoxFile(id: 13, path: 'user-files/101/uploaded.pdf'),
    ]);
  }

  @override
  Future<Either<Failure, List<SaveBoxFile>>> delete(int id) async {
    ++deletes;
    return const Right([]);
  }

  @override
  Future<Either<Failure, Unit>> requestPinReset() async {
    ++resets;
    return const Right(unit);
  }

  @override
  void lock() {
    ++locks;
  }
}

class Picker extends MediaPickerUtils {
  Picker() : super(ImagePicker());
  List<PlatformFile> files = [];
  @override
  Future<List<PlatformFile>> pickFiles({
    List<String>? extensions,
    bool multiple = false,
  }) async => files;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (const bool.fromEnvironment('SAVE_BOX_PREVIEWS')) {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      // Flutter's host test renderer lacks platform fallback for Arabic.
      const fallback = String.fromEnvironment('ARABIC_PREVIEW_FONT');
      if (fallback.isNotEmpty) {
        final font = await File(fallback).readAsBytes();
        await (FontLoader(
          'Nunito',
        )..addFont(Future.value(ByteData.sublistView(font)))).load();
      }
    }
    await loadAuthFonts();
  });
  late GlobalKey preview;
  Future<void> capture(WidgetTester tester, String name) async {
    if (!const bool.fromEnvironment('SAVE_BOX_PREVIEWS')) return;
    await tester.runAsync(() async {
      final boundary =
          preview.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('tmp/account-review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<Repository> open(
    WidgetTester tester, {
    LanguageEnum language = LanguageEnum.english,
  }) async {
    final repository = Repository();
    preview = await pumpAuthApp(
      tester,
      language: language,
      route: const SaveBoxRoute(),
      afterInjection: () async {
        await AccountDesignFixture.install();
        await getIt<AuthBloc>().signIn(
          const SessionTokens(accessToken: 'test-session'),
        );
        await getIt.unregister<SaveBoxRepository>();
        getIt.registerSingleton<SaveBoxRepository>(repository);
      },
    );
    return repository;
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('account-editor-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> pin(WidgetTester tester, String value) async {
    final field = find.descendant(
      of: find.byKey(const ValueKey('save-box-pin')),
      matching: find.byType(EditableText),
    );
    await tester.enterText(field, value);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'wrong PIN keeps locked; reset email does not unlock; valid PIN permits confirmed deletion',
    (tester) async {
      final repository = await open(tester);
      expect(find.byKey(const ValueKey('save-box-upload')), findsNothing);
      await tap(tester, 'save-box-reset');
      expect(repository.resets, 1);
      expect(find.byKey(const ValueKey('save-box-upload')), findsNothing);
      await pin(tester, '0123');
      await tap(tester, 'save-box-open');
      expect(find.text('Invalid PIN'), findsOneWidget);
      expect(find.text('document.pdf'), findsNothing);
      repository.wrong = false;
      await tap(tester, 'save-box-open');
      expect(find.text('document.pdf'), findsOneWidget);
      await tap(tester, 'save-box-file-12');
      await tap(tester, 'save-box-delete');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.deletes, 0);
      await tap(tester, 'save-box-file-12');
      await tap(tester, 'save-box-delete');
      await tester.pumpAndSettle();
      await tap(tester, 'save-box-confirm-delete');
      expect(repository.deletes, 1);
      expect(find.text('document.pdf'), findsNothing);
      expect(find.text('No files in your Safety Box yet.'), findsOneWidget);
      await tap(tester, 'save-box-lock');
      expect(find.byKey(const ValueKey('save-box-upload')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('leaving and reopening Save Box requires PIN again', (
    tester,
  ) async {
    final repository = await open(tester);
    repository.wrong = false;
    await pin(tester, '0123');
    await tap(tester, 'save-box-open');
    expect(find.text('document.pdf'), findsOneWidget);
    getIt<AppRouter>().maybePop();
    await tester.pumpAndSettle();
    expect(repository.locks, greaterThan(0));
    getIt<AppRouter>().push(const SaveBoxRoute());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('save-box-upload')), findsNothing);
    expect(find.text('document.pdf'), findsNothing);
  });
  testWidgets(
    'upload cancel makes no request; selected file replaces the list; background locks',
    (tester) async {
      final repository = await open(tester);
      repository.wrong = false;
      final picker = Picker();
      await getIt.unregister<MediaPickerUtils>();
      getIt.registerSingleton<MediaPickerUtils>(picker);
      await pin(tester, '0123');
      await tap(tester, 'save-box-open');
      await tap(tester, 'save-box-upload');
      await tap(tester, 'save-box-pick');
      expect(repository.uploads, 0);
      picker.files = [
        TestFile(name: 'uploaded.pdf', bytes: Uint8List.fromList([1, 2])),
      ];
      await tap(tester, 'save-box-pick');
      expect(repository.uploads, 0);
      await tap(tester, 'save-box-remove');
      expect(find.text('uploaded.pdf'), findsNothing);
      await tap(tester, 'save-box-pick');
      await tap(tester, 'save-box-confirm-upload');
      expect(repository.uploads, 1);
      expect(find.text('uploaded.pdf'), findsOneWidget);
      expect(find.text('document.pdf'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('save-box-upload')), findsNothing);
      expect(find.text('uploaded.pdf'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    },
  );
  for (final language in [LanguageEnum.english, LanguageEnum.arabic]) {
    testWidgets('vault and sheets in $language, lock closes the file menu', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = language == LanguageEnum.english
          ? const Size(393, 852)
          : const Size(320, 660);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final repo = await open(tester, language: language);
      repo.wrong = false;
      repo.files = [
        for (final (index, name) in [
          'Passport.pdf',
          'Emirates ID.pdf',
          'Birth certificate.pdf',
          'Passport photo.jpg',
          'Bank statement.pdf',
        ].indexed)
          SaveBoxFile(
            id: index + 1,
            path: 'user-files/101/$name',
            createdAt: DateTime(2026, 11, 12),
            size: [1258291, 880640, 2516582, 655360, 3250586][index],
          ),
      ];
      final picker = Picker()
        ..files = [
          TestFile(name: 'Residence visa.pdf', bytes: Uint8List(1887437)),
        ];
      await getIt.unregister<MediaPickerUtils>();
      getIt.registerSingleton<MediaPickerUtils>(picker);
      await capture(tester, 'pin-${language.name}');
      await pin(tester, '0123');
      await tap(tester, 'save-box-open');
      await capture(tester, 'vault-${language.name}');
      await tap(tester, 'save-box-upload');
      await tap(tester, 'save-box-pick');
      await capture(tester, 'upload-${language.name}');
      await tap(tester, 'save-box-dismiss');
      expect(repo.uploads, 0);
      await tap(tester, 'save-box-file-1');
      await capture(tester, 'menu-${language.name}');
      for (final action in ['view', 'download', 'share', 'delete']) {
        expect(find.byKey(ValueKey('save-box-$action')), findsOneWidget);
      }
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Passport.pdf'), findsNothing);
      expect(find.byKey(const ValueKey('save-box-pin')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'file action failures preserve the current list and never delete',
    (tester) async {
      final repo = await open(tester);
      repo.wrong = false;
      await pin(tester, '0123');
      await tap(tester, 'save-box-open');
      for (final action in ['view', 'download', 'share']) {
        await tap(tester, 'save-box-file-12');
        await tap(tester, 'save-box-$action');
        expect(find.text('document.pdf'), findsOneWidget);
      }
      expect(repo.reads, 3);
      expect(repo.deletes, 0);
    },
  );
  for (final action in SaveBoxAction.values) {
    test('one-time ${action.name} result discarded after handoff', () async {
      final repo = Repository()
        ..wrong = false
        ..readSuccess = true;
      final bloc = SaveBoxBloc(repository: repo);
      addTearDown(bloc.close);
      bloc.add(SaveBoxOpenRequested('0123'));
      await bloc.stream.firstWhere((s) => s is SaveBoxSuccessful);
      final results = bloc.stream.take(3).toList();
      bloc.add(SaveBoxFileRequested(12, action));
      final states = await results;
      final ready = states[1] as SaveBoxFileReady;
      expect(ready.action, action);
      expect(ready.file.name, 'document.pdf');
      expect(SaveBoxFileActions.canView(ready.file.type, ready.bytes), isTrue);
      expect(SaveBoxFileActions.canView('PNG', ready.bytes), isFalse);
      expect(bloc.state, isA<SaveBoxSuccessful>());
      expect(repo.reads, 1);
    });
  }
}
