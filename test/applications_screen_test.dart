import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/applications/data/repositories/design_applications_repository.dart';
import 'package:one11_group/features/applications/domain/entities/application.dart';
import 'package:one11_group/features/applications/domain/repositories/applications_repository.dart';
import 'package:one11_group/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/core/presentation/widgets/base_svg_icon.dart';
import 'helpers/auth_harness.dart';

class RepositorySpy extends DesignApplicationsRepository {
  int calls = 0;
  Completer<Either<Failure, List<ApplicationRecord>>>? response;
  @override
  Future<Either<Failure, List<ApplicationRecord>>> getApplications() {
    calls++;
    return response?.future ?? super.getApplications();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    // Widget tests have no platform fallback for Arabic glyphs.
    if (const bool.fromEnvironment('SAVE_APPLICATION_PREVIEWS') &&
        Platform.isMacOS) {
      final arabic = File('/System/Library/Fonts/SFArabic.ttf');
      if (await arabic.exists()) {
        await (FontLoader('Nunito')..addFont(
              arabic.readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
            ))
            .load();
      }
    }
    await loadAuthFonts();
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<GlobalKey> open(
    WidgetTester tester, {
    bool guest = false,
    bool detail = false,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    RepositorySpy? repository,
  }) async {
    return pumpAuthApp(
      tester,
      route: HomeRoute(
        children: [
          ApplicationsRoute(
            children: detail
                ? [ApplicationDetailRoute(applicationId: 'CBI-2041')]
                : null,
          ),
        ],
      ),
      language: language,
      theme: theme,
      afterInjection: () async {
        if (repository != null) {
          await getIt.unregister<ApplicationsRepository>();
          getIt.registerSingleton<ApplicationsRepository>(repository);
        }
        if (!guest) {
          await getIt<AuthBloc>().signIn(
            const SessionTokens(accessToken: 'applications-test-only'),
          );
        }
      },
      settleRoute: repository?.response == null,
    );
  }

  Future<void> reveal(WidgetTester tester, Finder target) async {
    if (target.evaluate().isNotEmpty) return;
    await tester.scrollUntilVisible(
      target,
      240,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('applications-screen')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a large application list builds only visible and nearby cards', (
    tester,
  ) async {
    final repository = RepositorySpy()..response = Completer();
    final records = List.generate(
      120,
      (index) => ApplicationRecord(
        id: 'large-$index',
        title: 'Application $index',
        arabicTitle: 'طلب',
        status: ApplicationStatus.inProgress,
        owner: DesignApplicationsRepository.ahmed,
        submitted: DateTime.utc(2026),
        type: 'test',
        arabicType: 'طلب',
        note: '',
        arabicNote: '',
      ),
    );
    await open(tester, repository: repository);
    repository.response!.complete(Right(records));
    await tester.pumpAndSettle();
    final cards = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith(
            'application-large-',
          ),
      skipOffstage: false,
    );
    expect(cards.evaluate().length, inInclusiveRange(1, 12));
    await reveal(tester, find.byKey(const ValueKey('application-large-10')));
    expect(find.byKey(const ValueKey('application-large-10')), findsOneWidget);
    expect(cards.evaluate().length, lessThan(15));
    expect(repository.calls, 1);
  });

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    if (key == 'applications-start' || key.startsWith('application-')) {
      await reveal(tester, finder);
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.3);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> preview(WidgetTester tester, GlobalKey key, String name) async {
    if (!const bool.fromEnvironment('SAVE_APPLICATION_PREVIEWS')) return;
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('tmp/applications-review/$name.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final language in LanguageEnum.values) {
    for (final filtered in [true, false]) {
      for (final compact in [true, false]) {
        testWidgets(
          'empty applications ${language.name} filtered=$filtered compact=$compact',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = compact
                ? const Size(320, 568)
                : const Size(402, 874);
            tester.platformDispatcher.textScaleFactorTestValue = compact
                ? 2
                : 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            final repo = RepositorySpy();
            if (!filtered) {
              repo.response = Completer()..complete(const Right([]));
            }
            final key = await open(
              tester,
              repository: repo,
              language: language,
              theme: language == LanguageEnum.arabic
                  ? ThemeMode.dark
                  : ThemeMode.light,
            );
            await tester.pumpAndSettle();
            if (filtered) {
              await tap(tester, 'applications-filter-inProgress');
              await tap(tester, 'applications-owner');
              await tap(tester, 'applications-owner-design-fatima');
            }
            expect(tester.takeException(), isNull);
            expect(
              find.byKey(const ValueKey('applications-start')),
              findsOneWidget,
            );
            expect(
              find.byKey(const ValueKey('applications-clear')),
              findsNothing,
            );
            expect(find.text('Clear filters'), findsNothing);
            expect(find.text('مسح عوامل التصفية'), findsNothing);
            if (!compact) {
              await preview(
                tester,
                key,
                '${language.name}-${filtered ? "filtered" : "first"}',
              );
            }
            if (filtered) {
              expect(
                find.byKey(const ValueKey('application-CBI-2041')),
                findsNothing,
              );
              await tap(tester, 'applications-filter-all');
              await tap(tester, 'applications-owner');
              await tap(tester, 'applications-owner-all');
              expect(
                find.byKey(const ValueKey('application-CBI-2041')),
                findsOneWidget,
              );
              await reveal(
                tester,
                find.byKey(const ValueKey('application-ATT-1987')),
              );
              expect(
                find.byKey(const ValueKey('application-ATT-1987')),
                findsOneWidget,
              );
              expect(repo.calls, 1);
            } else {
              expect(
                find.byKey(const ValueKey('applications-owner')),
                findsNothing,
              );
              expect(
                find.byKey(const ValueKey('applications-filter-all')),
                findsNothing,
              );
              expect(
                find.byKey(const ValueKey('applications-count')),
                findsNothing,
              );
              await tap(tester, 'applications-start');
              expect(
                find.byKey(const ValueKey('services-screen')),
                findsOneWidget,
              );
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
  testWidgets(
    'status filters have a single fill while pressed and after selection',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(402, 874);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final key = await open(tester);
      final filter = find.byKey(
        const ValueKey('applications-filter-inProgress'),
      );

      // Capture the whole touch target, including the area above and below the pill.
      Future<List<int>> pixels() async {
        final rect = tester.getRect(filter);
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final bytes = await tester.runAsync(() async {
          final image = await boundary.toImage();
          try {
            final data = (await image.toByteData())!.buffer.asUint8List();
            return [
              for (var y = rect.top.ceil(); y < rect.bottom.floor(); y++)
                ...data.sublist(
                  (y * image.width + rect.left.ceil()) * 4,
                  (y * image.width + rect.right.floor()) * 4,
                ),
            ];
          } finally {
            image.dispose();
          }
        });
        return bytes!;
      }

      for (var i = 0; i < 2; i++) {
        final idle = await pixels();
        final gesture = await tester.startGesture(tester.getCenter(filter));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 160));
        await tester.pump(const Duration(milliseconds: 160));
        expect(
          listEquals(await pixels(), idle),
          isTrue,
          reason: 'Press added a shadow',
        );
        await gesture.up();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 40));
        final selected = await pixels();
        await tester.pumpAndSettle();
        expect(
          listEquals(await pixels(), selected),
          isTrue,
          reason: 'Overlay lingered after release',
        );
        expect(find.text('1 application'), findsOneWidget);
      }
    },
  );
  testWidgets('Owner stays a compact neutral dropdown with the selected name', (
    tester,
  ) async {
    await open(tester);
    final owner = find.byKey(const ValueKey('applications-owner'));
    ButtonStyle ownerStyle() => tester.widget<TextButton>(owner).style!;
    final initial = ownerStyle().backgroundColor!.resolve({});
    final inactive = tester
        .widget<TextButton>(
          find.descendant(
            of: find.byKey(const ValueKey('applications-filter-completed')),
            matching: find.byType(TextButton),
          ),
        )
        .style!;
    expect(initial, inactive.backgroundColor!.resolve({}));
    expect(
      ownerStyle().padding!.resolve({})!.vertical,
      lessThan(inactive.padding!.resolve({})!.vertical),
    );
    expect(
      ownerStyle().overlayColor!.resolve({WidgetState.pressed}),
      Colors.transparent,
    );
    expect(
      find.descendant(of: owner, matching: find.text('All')),
      findsOneWidget,
    );
    await tap(tester, 'applications-owner');
    await tap(tester, 'applications-owner-design-ahmed');
    expect(ownerStyle().backgroundColor!.resolve({}), initial);
    expect(
      find.descendant(of: owner, matching: find.text('Owner')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: owner, matching: find.text('Ahmed Al Mansoori')),
      findsOneWidget,
    );
    await tap(tester, 'applications-owner');
    await tap(tester, 'applications-owner-all');
    expect(
      find.descendant(of: owner, matching: find.text('All')),
      findsOneWidget,
    );
  });

  testWidgets(
    'only Figma filters are shown, All keeps every backend badge and reopened record',
    (tester) async {
      final repo = RepositorySpy()..response = Completer();
      ApplicationRecord record(ApplicationStatus status) => ApplicationRecord(
        id: status.name,
        title: 'Case ${status.name}',
        arabicTitle: 'طلب',
        status: status,
        owner: DesignApplicationsRepository.ahmed,
        submitted: DateTime.utc(2026),
        type: 'Individual',
        arabicType: 'فردي',
        note: '',
        arabicNote: '',
      );
      const labels = {
        ApplicationStatus.inProgress: 'In progress',
        ApplicationStatus.submitted: 'Submitted',
        ApplicationStatus.completed: 'Completed',
        ApplicationStatus.rejected: 'Not approved',
        ApplicationStatus.unknown: 'Status unavailable',
      };
      await open(tester, repository: repo);
      repo.response!.complete(Right(labels.keys.map(record).toList()));
      await tester.pumpAndSettle();
      final tabs = find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key as ValueKey<String>).value.startsWith(
              'applications-filter-',
            ),
      );
      expect(
        tester.widgetList(tabs).map((w) => (w.key as ValueKey<String>).value),
        [
          'applications-filter-all',
          'applications-filter-inProgress',
          'applications-filter-actionNeeded',
          'applications-filter-submitted',
          'applications-filter-completed',
        ],
      );
      for (final entry in labels.entries) {
        final card = find.byKey(ValueKey('application-${entry.key.name}'));
        await reveal(tester, card);
        expect(
          find.descendant(of: card, matching: find.text(entry.value)),
          findsWidgets,
        );
      }
      final scroll = find
          .descendant(
            of: find.byKey(const ValueKey('applications-screen')),
            matching: find.byType(Scrollable),
          )
          .first;
      tester.state<ScrollableState>(scroll).position.jumpTo(0);
      await tester.pumpAndSettle();
      for (final name in ['inProgress', 'submitted', 'completed']) {
        await tap(tester, 'applications-filter-$name');
        expect(find.text('1 application'), findsOneWidget);
        expect(find.byKey(ValueKey('application-$name')), findsOneWidget);
      }
      expect(repo.calls, 1);
      await tap(tester, 'applications-filter-completed');
      repo.response = Completer()
        ..complete(Right([record(ApplicationStatus.inProgress)]));
      await tester
          .widget<RefreshIndicator>(
            find.descendant(
              of: find.byKey(const ValueKey('applications-screen')),
              matching: find.byType(RefreshIndicator),
            ),
          )
          .onRefresh();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('applications-filter-completed')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('application-inProgress')),
        findsOneWidget,
      );
      expect(find.text('1 application'), findsOneWidget);
    },
  );

  testWidgets('status and owner filters derive counts and preserve selection', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('4 applications'), findsOneWidget);
    await tap(tester, 'applications-filter-completed');
    expect(find.text('1 application'), findsOneWidget);
    expect(find.byKey(const ValueKey('application-ATT-1987')), findsOneWidget);
    expect(find.byKey(const ValueKey('application-CBI-2041')), findsNothing);
    await tap(tester, 'applications-owner');
    await tap(tester, 'applications-owner-design-ahmed');
    expect(find.text('0 applications'), findsOneWidget);
    await tap(tester, 'applications-filter-all');
    expect(find.text('3 applications'), findsOneWidget);
  });
  testWidgets('a missing owner resets on refresh without clearing the status', (
    tester,
  ) async {
    final repo = RepositorySpy();
    await open(tester, repository: repo);
    final records = (await repo.getApplications()).getOrElse(
      () => fail('Fixture'),
    );
    Future<void> refresh(List<ApplicationRecord> rows) async {
      repo.response = Completer()..complete(Right(rows));
      await tester
          .widget<RefreshIndicator>(
            find.descendant(
              of: find.byKey(const ValueKey('applications-screen')),
              matching: find.byType(RefreshIndicator),
            ),
          )
          .onRefresh();
      await tester.pumpAndSettle();
    }

    await tap(tester, 'applications-owner');
    await tap(tester, 'applications-owner-design-fatima');
    await refresh(records);
    expect(find.text('1 application'), findsOneWidget);
    final remaining = records
        .where((r) => r.owner.id == 'design-ahmed')
        .toList();
    // The API currently keys applicants by name. A corrected name changes
    // that key even if the application reference stays the same.
    final previous = records.singleWhere((r) => r.owner.id == 'design-fatima');
    final renamed = ApplicationRecord(
      id: previous.id,
      title: previous.title,
      arabicTitle: previous.arabicTitle,
      status: previous.status,
      owner: const ApplicationOwner('Fatma', 'Fatma', 'فاطمة'),
      submitted: previous.submitted,
      type: previous.type,
      arabicType: previous.arabicType,
      note: previous.note,
      arabicNote: previous.arabicNote,
    );
    await refresh([...remaining, renamed]);
    expect(find.text('4 applications'), findsOneWidget);
    await refresh(records);
    await tap(tester, 'applications-owner');
    await tap(tester, 'applications-owner-design-fatima');
    await refresh(remaining);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('applications-owner')),
        matching: find.text('All'),
      ),
      findsOneWidget,
    );
    expect(find.text('3 applications'), findsOneWidget);
    await refresh(records);
    expect(find.text('4 applications'), findsOneWidget);

    await tap(tester, 'applications-filter-inProgress');
    await tap(tester, 'applications-owner');
    await tap(tester, 'applications-owner-design-fatima');
    expect(find.text('0 applications'), findsOneWidget);
    await refresh(remaining);
    expect(find.text('1 application'), findsOneWidget);
    expect(find.byKey(const ValueKey('application-CBI-2041')), findsOneWidget);
  });
  testWidgets('details match chosen record and back retains list filter', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'applications-filter-inProgress');
    await tap(tester, 'application-CBI-2041');
    expect(
      find.byKey(const ValueKey('application-detail-screen')),
      findsOneWidget,
    );
    expect(find.text('Due diligence'), findsOneWidget);
    expect(find.text('Dubai, Business Bay'), findsOneWidget);
    await tap(tester, 'applications-back');
    expect(find.text('1 application'), findsOneWidget);
    await tap(tester, 'applications-filter-actionNeeded');
    await tap(tester, 'application-VIS-2102');
    expect(find.text('Visa application, Schengen'), findsOneWidget);
    expect(find.text('Due diligence'), findsNothing);
    expect(find.text('Dubai, Business Bay'), findsNothing);
  });
  testWidgets('guests never request customer applications', (tester) async {
    final repo = RepositorySpy();
    await open(tester, guest: true, repository: repo);
    expect(repo.calls, 0);
    expect(find.text('Sign in to view your applications.'), findsOneWidget);
    expect(find.text('Ahmed Al Mansoori'), findsNothing);
    await tap(tester, 'applications-sign-in');
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(repo.calls, 0);
  });
  for (final language in LanguageEnum.values) {
    for (final compact in [false, true]) {
      testWidgets('guest applications ${language.name} compact=$compact', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = compact
            ? const Size(320, 568)
            : const Size(402, 874);
        tester.platformDispatcher.textScaleFactorTestValue = compact
            ? 2.0
            : 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final repo = RepositorySpy();
        final key = await open(
          tester,
          guest: true,
          repository: repo,
          language: language,
          theme: language == LanguageEnum.arabic
              ? ThemeMode.dark
              : ThemeMode.light,
        );
        final signIn = find.byKey(const ValueKey('applications-sign-in'));
        final start = find.byKey(const ValueKey('applications-start'));
        expect(
          find.byKey(const ValueKey('applications-filter-all')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('applications-owner')), findsNothing);
        expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
        expect(tester.getSize(signIn).height, greaterThanOrEqualTo(48));
        expect(
          tester.getBottomLeft(signIn).dy,
          lessThan(tester.getTopLeft(start).dy),
        );
        if (!compact) {
          expect(signIn.hitTestable(), findsOneWidget);
          expect(start.hitTestable(), findsOneWidget);
          await preview(tester, key, '${language.name}-guest');
        }
        await tap(tester, 'applications-start');
        expect(find.byKey(const ValueKey('services-screen')), findsOneWidget);
        expect(repo.calls, 0);
        expect(tester.takeException(), isNull);
      });
    }
  }
  testWidgets('sign out disposes in-flight private response', (tester) async {
    final repo = RepositorySpy()..response = Completer();
    await open(tester, repository: repo);
    await getIt<AuthBloc>().signOut();
    await tester.pumpAndSettle();
    repo.response!.complete(
      await DesignApplicationsRepository().getApplications(),
    );
    await tester.pumpAndSettle();
    expect(find.text('Ahmed Al Mansoori'), findsNothing);
    expect(find.text('Sign in to view your applications.'), findsOneWidget);
  });
  testWidgets('new application selects Services within shared navigation', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'applications-start');
    expect(find.byKey(const ValueKey('services-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-navigation-bar')), findsOneWidget);
  });
  testWidgets('Documents and Fees center the icon and label as a group', (
    tester,
  ) async {
    await open(tester, detail: true);
    for (final name in ['documents', 'fees']) {
      final button = find.byKey(ValueKey('application-$name'));
      final icon = find.descendant(
        of: button,
        matching: find.byType(BaseSvgIcon),
      );
      final label = find.descendant(of: button, matching: find.byType(Text));
      final group = tester.getRect(icon).expandToInclude(tester.getRect(label));
      expect(group.center.dx, closeTo(tester.getCenter(button).dx, 1));
    }
  });
  testWidgets('detail sign out clears customer data immediately', (
    tester,
  ) async {
    await open(tester, detail: true);
    expect(find.text('Dubai, Business Bay'), findsOneWidget);
    await getIt<AuthBloc>().signOut();
    await tester.pumpAndSettle();
    expect(find.text('Dubai, Business Bay'), findsNothing);
    expect(find.text('Sign in to view your applications.'), findsOneWidget);
  });
  for (final size in [
    const Size(320, 568),
    const Size(393, 852),
    const Size(430, 932),
    const Size(852, 393),
    const Size(768, 1024),
    const Size(280, 653),
    const Size(568, 320),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 1.5, 2.0, 3.0]) {
          for (final detail in [false, true]) {
            testWidgets(
              'responsive $size ${language.name} $theme scale $scale detail $detail',
              (tester) async {
                tester.view.devicePixelRatio = 1;
                tester.view.physicalSize = size;
                tester.platformDispatcher.textScaleFactorTestValue = scale;
                addTearDown(tester.view.resetPhysicalSize);
                addTearDown(tester.view.resetDevicePixelRatio);
                addTearDown(
                  tester.platformDispatcher.clearTextScaleFactorTestValue,
                );
                await open(
                  tester,
                  detail: detail,
                  language: language,
                  theme: theme,
                );
                expect(tester.takeException(), isNull);
                final scroll = find
                    .descendant(
                      of: find.byKey(
                        ValueKey(
                          detail
                              ? 'application-detail-screen'
                              : 'applications-screen',
                        ),
                      ),
                      matching: find.byType(Scrollable),
                    )
                    .first;
                final position = tester.state<ScrollableState>(scroll).position;
                position.jumpTo(position.maxScrollExtent);
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
                expect(
                  find
                      .byKey(
                        ValueKey(
                          detail ? 'application-fees' : 'applications-start',
                        ),
                      )
                      .hitTestable(),
                  findsOneWidget,
                );
              },
            );
          }
        }
      }
    }
  }
}
