import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/applications/data/repositories/design_applications_repository.dart';
import 'package:one11_group/features/applications/domain/entities/application.dart';
import 'package:one11_group/features/applications/domain/repositories/applications_repository.dart';
import 'package:one11_group/injection.dart';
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
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);
  Future<void> open(
    WidgetTester tester, {
    bool guest = false,
    bool detail = false,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    RepositorySpy? repository,
  }) async {
    await pumpAuthApp(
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
          await getIt<AuthCubit>().signIn(
            const SessionTokens(accessToken: 'applications-test-only'),
          );
        }
      },
      settleRoute: repository?.response == null,
    );
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey(key));
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.3);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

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
  });
  testWidgets('sign out disposes in-flight private response', (tester) async {
    final repo = RepositorySpy()..response = Completer();
    await open(tester, repository: repo);
    await getIt<AuthCubit>().signOut();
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
  testWidgets('detail sign out clears customer data immediately', (
    tester,
  ) async {
    await open(tester, detail: true);
    expect(find.text('Dubai, Business Bay'), findsOneWidget);
    await getIt<AuthCubit>().signOut();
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
