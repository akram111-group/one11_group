import 'package:dartz/dartz.dart';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:one11_group/core/utils/media_picker_utils.dart';
import 'save_box_repository_test.dart' show TestFile;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/account/domain/entities/safety_box_pin.dart';
import 'package:one11_group/features/safety_box/domain/entities/save_box_file.dart';
import 'package:one11_group/features/safety_box/domain/repositories/save_box_repository.dart';
import 'package:one11_group/injection.dart';
import 'helpers/auth_harness.dart';

class Repository implements SaveBoxRepository {
  int opens = 0, resets = 0, deletes = 0, locks = 0;
  bool wrong = true;
  int uploads = 0;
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
        : const Right([
            SaveBoxFile(id: 12, path: 'user-files/101/document.pdf'),
          ]);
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
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<Repository> open(WidgetTester tester) async {
    final repository = Repository();
    await pumpAuthApp(
      tester,
      route: const SaveBoxRoute(),
      afterInjection: () async {
        await getIt<AuthCubit>().signIn(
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
    await tester.ensureVisible(finder);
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
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(repository.deletes, 0);
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      await tap(tester, 'save-box-confirm-delete');
      expect(repository.deletes, 1);
      expect(find.text('document.pdf'), findsNothing);
      expect(find.text('No files in your Save Box yet.'), findsOneWidget);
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
      expect(repository.uploads, 0);
      picker.files = [
        TestFile(name: 'uploaded.pdf', bytes: Uint8List.fromList([1, 2])),
      ];
      await tap(tester, 'save-box-upload');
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
}
