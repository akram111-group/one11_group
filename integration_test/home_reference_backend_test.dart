import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/home_reference_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  for (final arabic in [false, true]) {
    testWidgets(
      'Home community, News and Suggestion ${arabic ? 'Arabic dark' : 'English light'}',
      (tester) async {
        await configureInjection('dev');
        final fixture = await HomeReferenceFixture.install(joinedIds: {3});
        addTearDown(fixture.close);
        final settings = getIt<SettingsBloc>();
        final language = settings.language, theme = settings.themeMode;
        addTearDown(() async {
          settings.add(SettingsLanguageChanged(language));
          await settings.stream.first;
          settings.add(SettingsThemeChanged(theme));
          await settings.stream.first;
        });
        settings.add(
          SettingsLanguageChanged(
            arabic ? LanguageEnum.arabic : LanguageEnum.english,
          ),
        );
        await settings.stream.first;
        settings.add(
          SettingsThemeChanged(arabic ? ThemeMode.dark : ThemeMode.light),
        );
        await settings.stream.first;
        runApp(const App());
        await tester.pumpAndSettle();
        final router = getIt<AppRouter>();
        await router.replaceAll([const HomeRoute()]);
        await tester.pumpAndSettle();
        Future<void> tap(String key) async {
          final target = find.byKey(ValueKey(key));
          if (target.evaluate().isEmpty) {
            final scroll = tester.state<ScrollableState>(
              find.byType(Scrollable).first,
            );
            scroll.position.jumpTo(scroll.position.maxScrollExtent);
            await tester.pumpAndSettle();
          }
          await tester.ensureVisible(target);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }

        expect(find.byKey(const ValueKey('home-sign-in')), findsNothing);
        expect(find.text('12'), findsOneWidget);
        expect(find.text(arabic ? 'البرامج' : 'Programmes'), findsOneWidget);
        expect(find.text('40+'), findsOneWidget);
        expect(find.text(arabic ? 'الدول' : 'Countries'), findsOneWidget);
        expect(find.text(arabic ? '15 سنة' : '15 yrs'), findsOneWidget);
        expect(find.text(arabic ? 'الخبرة' : 'Experience'), findsOneWidget);
        await tap('home-nearby');
        expect(
          find.byKey(const ValueKey('community-browser-3')),
          findsOneWidget,
        );
        await router.maybePop();
        await tester.pumpAndSettle();
        await tap('home-shortcut-news');
        expect(find.byKey(const ValueKey('news-filter-17')), findsOneWidget);
        await tap('news-article-1');
        expect(
          find.text(arabic ? 'تفاصيل الخبر.' : 'Overview'),
          findsOneWidget,
        );
        await router.maybePop();
        await tester.pumpAndSettle();
        await router.maybePop();
        await tester.pumpAndSettle();
        await tap('home-suggestion');
        Future<void> enter(String key, String value) async {
          final field = find.descendant(
            of: find.byKey(ValueKey(key)),
            matching: find.byType(EditableText),
          );
          await tester.ensureVisible(field);
          await tester.pumpAndSettle();
          await tester.tap(field);
          await tester.pumpAndSettle();
          await tester.enterText(field, value);
        }

        await enter('suggestion-name', 'Fixture Designer');
        await enter('suggestion-email', 'fixture@example.com');
        await enter('suggestion-message', 'Fixture suggestion only.');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        fixture.content.suggestionStatus = 422;
        await tap('suggestion-send');
        expect(find.byKey(const ValueKey('suggestion-sheet')), findsOneWidget);
        await enter('suggestion-email', 'corrected@example.com');
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        fixture.content.suggestionStatus = 201;
        await tap('suggestion-send');
        expect(find.byKey(const ValueKey('suggestion-sheet')), findsNothing);
        expect(
          fixture.content.requests.where((r) => r.path == 'submit-suggestion'),
          hasLength(2),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
