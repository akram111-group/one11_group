import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/features/settings/presentation/blocs/settings/settings_bloc.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/features/suggestion/presentation/widgets/suggestion_sheet.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'fixtures/home_reference_fixture.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Suggestion modal native layout and isolated submission', (
    tester,
  ) async {
    await configureInjection('dev');
    addTearDown(resetInjection);
    final fixture = await HomeReferenceFixture.install(authenticated: false);
    addTearDown(fixture.close);
    runApp(const App());
    await tester.pumpAndSettle();
    final settings = getIt<SettingsBloc>();
    final language = settings.language;
    final theme = settings.themeMode;
    addTearDown(() async {
      settings.add(SettingsLanguageChanged(language));
      await settings.stream.first;
      settings.add(SettingsThemeChanged(theme));
      await settings.stream.first;
    });
    settings.add(SettingsLanguageChanged(LanguageEnum.english));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.light));
    await settings.stream.first;
    unawaited(getIt<AppRouter>().push(const HomeRoute()));
    await tester.pumpAndSettle();
    Future<void> open() async {
      final button = find.byKey(const ValueKey('home-suggestion'));
      if (button.evaluate().isEmpty) {
        await tester.scrollUntilVisible(
          button,
          300,
          scrollable: find.byType(Scrollable).first,
        );
      }
      await Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    await open();
    if (Platform.isAndroid) await binding.convertFlutterSurfaceToImage();
    final platform = Platform.isIOS ? 'ios' : 'android';
    await binding.takeScreenshot('suggestion-$platform-en');
    Finder field(String name) => find.descendant(
      of: find.byKey(ValueKey(name)),
      matching: find.byType(EditableText),
    );
    for (final entry in {
      'suggestion-name': 'Designer',
      'suggestion-email': 'designer@example.com',
      'suggestion-message': 'Please add search filters.',
    }.entries) {
      await Scrollable.ensureVisible(
        tester.element(field(entry.key)),
        alignment: 0.4,
      );
      await tester.pumpAndSettle();
      await tester.enterText(field(entry.key), entry.value);
    }
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final send = find.byKey(const ValueKey('suggestion-send'));
    await Scrollable.ensureVisible(tester.element(send));
    await tester.pumpAndSettle();
    await tester.tap(send);
    await tester.pumpAndSettle();
    final request = fixture.content.requests
        .where((r) => r.path == 'submit-suggestion')
        .single;
    expect(request.data, {
      'name': 'Designer',
      'email': 'designer@example.com',
      'body': 'Please add search filters.',
    });
    expect(request.headers.containsKey('Authorization'), isFalse);
    expect(find.byType(SuggestionSheet), findsNothing);
    expect(
      find.text('Thank you. Your suggestion has been sent.'),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    settings.add(SettingsLanguageChanged(LanguageEnum.arabic));
    await settings.stream.first;
    settings.add(SettingsThemeChanged(ThemeMode.dark));
    await settings.stream.first;
    await tester.pumpAndSettle();
    await open();
    await binding.takeScreenshot('suggestion-$platform-ar-dark');
    final mobile = field('suggestion-mobile');
    await tester.ensureVisible(mobile);
    await tester.enterText(mobile, '+٩٧١ ۵۰ ١٢٣ ٤٥٦٧');
    expect(
      tester.widget<EditableText>(mobile).controller.text,
      '+971 50 123 4567',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('suggestion-close')));
    await tester.pumpAndSettle();
    expect(find.byType(SuggestionSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
