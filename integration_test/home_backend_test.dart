import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/utils/app_settings.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/home_backend_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final arabic in [false, true]) {
    testWidgets(
      'Home public API cards and search ${arabic ? 'Arabic dark' : 'English light'}',
      (tester) async {
        await configureInjection('dev');
        final fixture = HomeBackendFixture();
        addTearDown(fixture.close);
        await fixture.install();
        final settings = getIt<AppSettings>();
        final originalLanguage = settings.language;
        final originalTheme = settings.themeMode;
        addTearDown(() async {
          await settings.setLanguage(originalLanguage);
          await settings.setThemeMode(originalTheme);
        });
        await getIt<AppSettings>().setLanguage(
          arabic ? LanguageEnum.arabic : LanguageEnum.english,
        );
        await getIt<AppSettings>().setThemeMode(
          arabic ? ThemeMode.dark : ThemeMode.light,
        );
        runApp(const App());
        await tester.pumpAndSettle();
        await getIt<AppRouter>().replaceAll([const HomeRoute()]);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('home-service-citizenship')),
          findsOneWidget,
        );
        expect(fixture.adapter.requests.single.queryParameters, {
          'quick_access': 1,
          'limit': 4,
        });
        final search = find.descendant(
          of: find.byKey(const ValueKey('home-search')),
          matching: find.byType(EditableText),
        );
        Future<void> query(String value) async {
          await tester.ensureVisible(search);
          await tester.pumpAndSettle();
          if (value.isEmpty) {
            final clear = find.descendant(
              of: find.byKey(const ValueKey('home-search')),
              matching: find.byType(IconButton),
            );
            await tester.tap(clear);
          } else {
            await tester.tap(search);
            await tester.pumpAndSettle();
            await tester.enterText(search, value);
          }
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
          FocusManager.instance.primaryFocus?.unfocus();
          await tester.pumpAndSettle();
          final scroll = tester.state<ScrollableState>(
            find.byType(Scrollable).first,
          );
          scroll.position.jumpTo(scroll.position.maxScrollExtent);
          await tester.pumpAndSettle();
        }

        await query('passport');
        expect(
          find.byKey(const ValueKey('home-service-api-100')),
          findsOneWidget,
        );
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await binding.takeScreenshot(
          'home-api-search-${arabic ? 'ar-dark' : 'en'}',
        );
        final more = find.byKey(const ValueKey('home-search-more'));
        await tester.ensureVisible(more);
        await tester.pumpAndSettle();
        await tester.tap(more);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('home-service-api-110')),
          findsOneWidget,
        );
        expect(more, findsNothing);
        await query('');
        expect(fixture.adapter.requests, hasLength(3));

        expect(
          find.byKey(const ValueKey('home-service-citizenship')),
          findsOneWidget,
        );
        fixture.adapter.failSearch = true;
        await query('retry');
        expect(find.byType(BaseErrorWidget), findsOneWidget);
        fixture.adapter.failSearch = false;
        // Reuse the shared error component's button, independent of translation.
        final button = find.descendant(
          of: find.byType(BaseErrorWidget),
          matching: find.byType(ElevatedButton),
        );
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(find.byType(BaseErrorWidget), findsNothing);
        expect(
          find.byKey(const ValueKey('home-service-api-100')),
          findsOneWidget,
        );
        await query('empty');
        expect(
          find.byKey(const ValueKey('home-service-api-100')),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
