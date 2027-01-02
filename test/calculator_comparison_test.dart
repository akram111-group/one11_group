import 'dart:io';
import 'dart:ui' as ui;

import 'package:dartz/dartz.dart' show Either, Left, Right;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';
import 'package:one11_group/core/utils/app_share_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_estimate.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_applicant.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_household.dart';
import 'package:one11_group/features/calculator/domain/repositories/calculator_repository.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/calculator_fixture.dart';
import 'helpers/auth_harness.dart';

class _Share extends AppShareUtils {
  int calls = 0;

  @override
  Future<ShareResult> sharePdf(
    BuildContext context,
    Uint8List bytes,
    String filename,
  ) async {
    calls++;
    expect(filename, '111-Group-Estimate.pdf');
    expect(bytes, [1, 2, 3]);
    return const ShareResult('', ShareResultStatus.dismissed);
  }
}

class _Quotes extends CalculatorFixture {
  bool failExport = false;
  int exports = 0;
  Map<String, int>? exported;
  String? locale;
  @override
  Future<Either<Failure, Uint8List>> exportPdf(
    CalculatorEstimateRequest request, {
    required Map<String, int> selectedTypes,
    required String language,
  }) async {
    exported = selectedTypes;
    locale = language;
    exports++;
    if (failExport) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.timeout));
    }
    return Right(Uint8List.fromList([1, 2, 3]));
  }

  final requests = <CalculatorEstimateRequest>[];
  int running = 0, peak = 0;
  @override
  Future<Either<Failure, CalculatorEstimateOutcome>> getEstimate(
    CalculatorEstimateRequest request,
  ) async {
    requests.add(request);
    running++;
    if (running > peak) peak = running;
    await Future<void>.delayed(const Duration(milliseconds: 30));
    running--;
    final id = request.applicant.programme.id;
    if (id == 'portugal' && requests.length == 4) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.timeout));
    }
    if (id == 'turkiye') {
      return const Right(ProgrammeIneligible('Not eligible', 'غير مؤهل'));
    }
    return Right(
      ProgrammeQuote([
        ProgrammeCost(
          'Contribution',
          'مساهمة',
          id == 'st-kitts-nevis' ? r'$250,000' : r'$230,000',
          ['Contribution fee'],
          ['رسوم المساهمة'],
          typeId: id == 'portugal' ? 9 : 3,
        ),
        const ProgrammeCost(
          'Investment',
          'استثمار',
          r'$400,000',
          ['Property investment'],
          ['استثمار عقاري'],
          typeId: 5,
        ),
      ]),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadAuthFonts();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);

  testWidgets(
    'Single estimate export can retry after failure and cancellation',
    (tester) async {
      final repo = _Quotes()..failExport = true;
      final share = _Share();
      final country = repo.catalogue.programmes.first;
      await pumpAuthApp(
        tester,
        route: CalculatorResultRoute(
          request: CalculatorEstimateRequest(
            applicant: CalculatorApplicantDetails(
              programme: country,
              nationality: repo.applicantOptions.nationalities.first,
              age: 35,
            ),
            household: CalculatorHouseholdDraft({}),
          ),
        ),
        afterInjection: () async {
          await getIt.unregister<CalculatorRepository>();
          getIt.registerSingleton<CalculatorRepository>(repo);
          await getIt.unregister<AppShareUtils>();
          getIt.registerSingleton<AppShareUtils>(share);
        },
      );
      final button = find.byKey(const ValueKey('calculator-share-pdf'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(repo.exports, 1);
      expect(share.calls, 0);
      repo.failExport = false;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      for (var i = 1; i <= 2; i++) {
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(share.calls, i);
        expect(repo.exported, {country.id: 3});
      }
    },
  );

  for (final language in LanguageEnum.values) {
    testWidgets(
      'Select all carries one household through all estimates in $language',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        final arabic = language == LanguageEnum.arabic;
        tester.view.physicalSize = arabic
            ? const Size(320, 640)
            : const Size(393, 852);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = _Quotes();
        final share = _Share();
        final preview = await pumpAuthApp(
          tester,
          route: CalculatorRoute(),
          language: language,
          theme: arabic ? ThemeMode.dark : ThemeMode.light,
          afterInjection: () async {
            await getIt.unregister<CalculatorRepository>();
            getIt.registerSingleton<CalculatorRepository>(repo);
            await getIt.unregister<AppShareUtils>();
            getIt.registerSingleton<AppShareUtils>(share);
          },
        );
        Future<void> capture(String name) async {
          if (!const bool.fromEnvironment('SAVE_CALCULATOR_PREVIEWS') ||
              arabic) {
            return;
          }
          await tester.runAsync(() async {
            final boundary =
                preview.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 1.5);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('tmp/calculator-multi/$name.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }

        Future<void> tap(String key) async {
          final target = find.byKey(ValueKey(key));
          if (target.evaluate().isEmpty) {
            await tester.scrollUntilVisible(
              target,
              160,
              scrollable: find.byType(Scrollable).first,
            );
          }
          await Scrollable.ensureVisible(
            tester.element(target),
            alignment: 0.35,
          );
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        await tester.runAsync(
          () => Future.wait([
            for (final programme in repo.catalogue.programmes)
              precacheImage(
                AssetImage(programme.image.path),
                tester.element(
                  find.byKey(const ValueKey('calculator-select-all')),
                ),
              ),
          ]),
        );
        await tester.pumpAndSettle();
        await capture('selection');
        await tester.tap(find.byKey(const ValueKey('calculator-select-all')));
        await tester.pumpAndSettle();
        await capture('all');
        for (var i = 0; i < 3; i++) {
          await tap('calculator-continue');
        }
        expect(repo.requests, hasLength(4));
        expect(repo.peak, 3);
        expect(
          repo.requests.map((e) => e.applicant.programme.id),
          repo.catalogue.programmes.map((e) => e.id),
        );
        expect(
          repo.requests.every(
            (e) =>
                e.applicant.additionalProgrammes.isEmpty &&
                e.applicant.age == 38 &&
                e.applicant.nationality.id == 'AE' &&
                identical(e.household, repo.requests.first.household),
          ),
          isTrue,
        );
        expect(find.text(arabic ? 'غير مؤهل' : 'Not eligible'), findsOneWidget);
        await tap('calculator-retry-portugal');
        expect(repo.requests, hasLength(5));
        expect(repo.requests.last.applicant.programme.id, 'portugal');
        expect(
          find.byKey(const ValueKey('calculator-retry-portugal')),
          findsNothing,
        );
        tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position
            .jumpTo(0);
        await tester.pumpAndSettle();
        await capture('comparison');
        await tester.tap(
          find.text(repo.catalogue.programmes.first.label(arabic)),
        );
        await tester.pumpAndSettle();
        await tap('calculator-cost-option');
        await tester.tap(find.text(arabic ? 'استثمار' : 'Investment').last);
        await tester.pumpAndSettle();
        expect(
          find.text(arabic ? 'استثمار عقاري' : 'Property investment'),
          findsOneWidget,
        );
        expect(find.text(r'$230,000'), findsNWidgets(2));
        expect(repo.requests, hasLength(5));
        await tap('calculator-share-pdf');
        expect(repo.exported, {
          'st-kitts-nevis': 5,
          'antigua-barbuda': 3,
          'portugal': 9,
        });
        expect(repo.locale, arabic ? 'ar' : 'en');
        expect(share.calls, 1);
        await tap('calculator-result-back');
        await tap('calculator-back');
        await tap('calculator-back');
        expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
