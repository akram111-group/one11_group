import 'dart:async';
import 'package:dartz/dartz.dart' show Either, Left;
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/calculator/presentation/screens/calculator_applicant_screen.dart';
import 'package:one11_group/features/citizenship/data/datasources/local/citizenship_design_content.dart';
import 'package:one11_group/features/citizenship/data/repositories/design_citizenship_repository.dart';
import 'package:one11_group/features/citizenship/domain/entities/citizenship_programme.dart';
import 'package:one11_group/features/citizenship/domain/repositories/citizenship_repository.dart';
import 'package:one11_group/injection.dart';
import 'helpers/auth_harness.dart';

class CitizenshipSpy extends DesignCitizenshipRepository {
  CitizenshipSpy() : super(CitizenshipDesignContent());
  Failure? overviewFailure, countriesFailure;
  Completer<Either<Failure, CitizenshipOverview>>? overviewResponse;
  @override
  Future<Either<Failure, CitizenshipOverview>> getOverview() async {
    if (overviewResponse != null) return overviewResponse!.future;
    if (overviewFailure != null) return Left(overviewFailure!);
    return super.getOverview();
  }

  @override
  Future<Either<Failure, List<CitizenshipCountry>>> getCountries() async {
    if (countriesFailure != null) return Left(countriesFailure!);
    return super.getCountries();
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
  Future<CitizenshipSpy> open(
    WidgetTester tester, {
    String? country,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    CitizenshipSpy? repository,
  }) async {
    final repo = repository ?? CitizenshipSpy();
    await pumpAuthApp(
      tester,
      route: country == null
          ? const CitizenshipRoute()
          : CitizenshipCountryRoute(countryId: country),
      language: language,
      theme: theme,
      afterInjection: () async {
        await getIt.unregister<CitizenshipRepository>();
        getIt.registerSingleton<CitizenshipRepository>(repo);
      },
      settleRoute: repo.overviewResponse == null,
    );
    return repo;
  }

  Future<void> tap(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey(key));
    await Scrollable.ensureVisible(tester.element(target), alignment: .3);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Finder pageScroll(bool country) => find
      .descendant(
        of: find.byKey(
          ValueKey(
            country ? 'citizenship-country-screen' : 'citizenship-screen',
          ),
        ),
        matching: find.byType(Scrollable),
      )
      .first;
  Future<void> end(WidgetTester tester, {required bool country}) async {
    final position = tester
        .state<ScrollableState>(pageScroll(country))
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'all programme sections, country choices and detail tabs are connected',
    (tester) async {
      await open(tester);
      for (final title in [
        'Programme overview',
        'Investment options',
        'Eligibility criteria',
        'Application process',
        'Benefits',
      ]) {
        expect(find.text(title), findsOneWidget);
      }
      await tap(tester, 'citizenship-primary-action');
      expect(
        find.byKey(const ValueKey('citizenship-country-picker')),
        findsOneWidget,
      );
      for (final id in [
        'antigua-barbuda',
        'dominica',
        'st-kitts-nevis',
        'turkiye',
        'egypt',
      ]) {
        expect(find.byKey(ValueKey('citizenship-country-$id')), findsOneWidget);
      }
      await tap(tester, 'citizenship-country-antigua-barbuda');
      expect(
        find.byKey(const ValueKey('citizenship-country-screen')),
        findsOneWidget,
      );
      expect(find.text("Saint John's"), findsOneWidget);
      expect(find.text('US\$230,000'), findsOneWidget);
      await tap(tester, 'citizenship-tab-steps');
      expect(find.text('Free consultation'), findsOneWidget);
      expect(find.text('Certificate and passport'), findsOneWidget);
      expect(find.text("Saint John's"), findsNothing);
      await tap(tester, 'citizenship-tab-documents');
      expect(find.text('Valid passport'), findsOneWidget);
      expect(find.text('Marriage certificate'), findsOneWidget);
      expect(find.text('Certificate and passport'), findsNothing);
      await tap(tester, 'citizenship-tab-overview');
      expect(find.text("Saint John's"), findsOneWidget);
    },
  );
  testWidgets('a different country never borrows Antigua facts or documents', (
    tester,
  ) async {
    await open(tester, country: 'dominica');
    expect(find.text('🇩🇲 Dominica'), findsOneWidget);
    expect(find.text('US\$200,000'), findsOneWidget);
    expect(find.text("Saint John's"), findsNothing);
    await tap(tester, 'citizenship-tab-documents');
    expect(find.text('Valid passport'), findsNothing);
    expect(
      find.text('More programme details will appear here when available.'),
      findsOneWidget,
    );
  });
  testWidgets('estimate handoff carries the selected country and minimum', (
    tester,
  ) async {
    await open(tester, country: 'antigua-barbuda');
    await tap(tester, 'citizenship-estimate');
    final screen = tester.widget<CalculatorApplicantScreen>(
      find.byType(CalculatorApplicantScreen),
    );
    expect(screen.programme.id, 'antigua-barbuda');
    expect(screen.programme.minimumInvestment, 230000);
    expect(screen.programme.currency, 'USD');
  });
  testWidgets('application entry is explicit about pending form availability', (
    tester,
  ) async {
    await open(tester, country: 'antigua-barbuda');
    await tap(tester, 'citizenship-primary-action');
    expect(find.text('Citizenship application'), findsOneWidget);
    expect(
      find.text(
        'The application form is being prepared. You can contact an adviser to get started.',
      ),
      findsOneWidget,
    );
    expect(find.text('Contact an adviser'), findsOneWidget);
  });
  testWidgets(
    'picker close and return from country preserve the landing scroll',
    (tester) async {
      await open(tester);
      await end(tester, country: false);
      final position = tester
          .state<ScrollableState>(pageScroll(false))
          .position;
      final offset = position.pixels;
      await tap(tester, 'citizenship-primary-action');
      await tap(tester, 'citizenship-picker-close');
      expect(position.pixels, offset);
      await tap(tester, 'citizenship-primary-action');
      await tap(tester, 'citizenship-country-antigua-barbuda');
      await tap(tester, 'citizenship-back');
      expect(position.pixels, offset);
      expect(
        find.byKey(const ValueKey('citizenship-country-screen')),
        findsNothing,
      );
    },
  );
  testWidgets(
    'overview and country loading failures retry; unknown IDs stay empty',
    (tester) async {
      final repo = CitizenshipSpy()
        ..overviewFailure = const ServerFailure(
          errorCode: ServerErrorCode.timeout,
        );
      await open(tester, repository: repo);
      expect(find.byType(BaseErrorWidget), findsOneWidget);
      repo.overviewFailure = null;
      tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
      await tester.pumpAndSettle();
      expect(find.text('Programme overview'), findsOneWidget);
      repo.countriesFailure = const ServerFailure(
        errorCode: ServerErrorCode.timeout,
      );
      await tap(tester, 'citizenship-primary-action');
      expect(find.byType(BaseErrorWidget), findsOneWidget);
      repo.countriesFailure = null;
      tester.widget<BaseErrorWidget>(find.byType(BaseErrorWidget)).onRetry!();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('citizenship-country-antigua-barbuda')),
        findsOneWidget,
      );
      await tap(tester, 'citizenship-picker-close');
      unawaited(
        getIt<AppRouter>().push(CitizenshipCountryRoute(countryId: 'unknown')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BaseErrorWidget), findsOneWidget);
      expect(find.text('US\$230,000'), findsNothing);
    },
  );
  testWidgets('late overview responses are ignored after leaving the screen', (
    tester,
  ) async {
    final repo = CitizenshipSpy()..overviewResponse = Completer();
    await open(tester, repository: repo);
    unawaited(getIt<AppRouter>().maybePop());
    await tester.pumpAndSettle();
    repo.overviewResponse!.complete(
      await DesignCitizenshipRepository(
        CitizenshipDesignContent(),
      ).getOverview(),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('citizenship-screen')), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Home citizenship card opens the programme and Back returns', (
    tester,
  ) async {
    await pumpAuthApp(tester, route: const HomeRoute());
    final card = find.byKey(const ValueKey('home-service-citizenship'));
    await tester.scrollUntilVisible(
      card,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('citizenship-screen')), findsOneWidget);
    await tap(tester, 'citizenship-back');
    expect(find.byKey(const ValueKey('home-navigation-bar')), findsOneWidget);
  });
  testWidgets('Services citizenship card opens the same programme', (
    tester,
  ) async {
    await pumpAuthApp(
      tester,
      route: const HomeRoute(children: [ServicesRoute()]),
    );
    await tap(tester, 'catalogue-service-citizenship');
    expect(find.byKey(const ValueKey('citizenship-screen')), findsOneWidget);
    await tap(tester, 'citizenship-back');
    expect(find.byKey(const ValueKey('services-screen')), findsOneWidget);
  });
  for (final size in [
    const Size(280, 653),
    const Size(320, 568),
    const Size(393, 852),
    const Size(852, 393),
    const Size(768, 1024),
    const Size(568, 320),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 1.5, 2.0, 3.0]) {
          for (final section in [
            'landing',
            'picker',
            'overview',
            'steps',
            'documents',
          ]) {
            testWidgets(
              'CBI responsive $size ${language.name} $theme scale $scale $section',
              (tester) async {
                tester.view.devicePixelRatio = 1;
                tester.view.physicalSize = size;
                tester.platformDispatcher.textScaleFactorTestValue = scale;
                addTearDown(tester.view.resetPhysicalSize);
                addTearDown(tester.view.resetDevicePixelRatio);
                addTearDown(
                  tester.platformDispatcher.clearTextScaleFactorTestValue,
                );
                final country = section != 'landing' && section != 'picker';
                await open(
                  tester,
                  country: country ? 'antigua-barbuda' : null,
                  language: language,
                  theme: theme,
                );
                if (section == 'picker') {
                  await tap(tester, 'citizenship-primary-action');
                  final help = find.byKey(
                    const ValueKey('citizenship-country-help'),
                  );
                  await Scrollable.ensureVisible(
                    tester.element(help),
                    alignment: .8,
                  );
                  await tester.pumpAndSettle();
                  expect(help.hitTestable(), findsOneWidget);
                } else {
                  if (section == 'steps' || section == 'documents') {
                    await tap(tester, 'citizenship-tab-$section');
                  }
                  await end(tester, country: country);
                  expect(
                    find
                        .byKey(const ValueKey('citizenship-primary-action'))
                        .hitTestable(),
                    findsOneWidget,
                  );
                }
                expect(tester.takeException(), isNull);
              },
            );
          }
        }
      }
    }
  }
}
