import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/widgets/base_sheet/base_sheet.dart';
import 'package:one11_group/core/presentation/widgets/dropdowns/searchable_option_list.dart';
import 'package:one11_group/core/theme/app_theme.dart';
import 'package:one11_group/gen/localizations_generated/l10n.dart';
import 'helpers/auth_harness.dart';

void main() {
  setUpAll(loadAuthFonts);
  for (final size in [
    const Size(280, 653),
    const Size(568, 320),
    const Size(768, 1024),
  ]) {
    for (final scale in [1.0, 3.0]) {
      for (final language in LanguageEnum.values) {
        for (final brightness in Brightness.values) {
          testWidgets(
            'large searchable list $size $scale $language $brightness',
            (tester) async {
              tester.view.devicePixelRatio = 1;
              tester.view.physicalSize = size;
              tester.platformDispatcher.textScaleFactorTestValue = scale;
              addTearDown(tester.view.resetDevicePixelRatio);
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetViewInsets);
              addTearDown(
                tester.platformDispatcher.clearTextScaleFactorTestValue,
              );
              int? selected;
              await tester.pumpWidget(
                ScreenUtilInit(
                  designSize: const Size(393, 852),
                  builder: (_, _) => MaterialApp(
                    theme: AppTheme.provideThemeData(
                      language: language,
                      brightness: brightness,
                    ),
                    locale: language.asLocale,
                    localizationsDelegates: const [
                      AppLocalizations.delegate,
                      GlobalMaterialLocalizations.delegate,
                      GlobalWidgetsLocalizations.delegate,
                      GlobalCupertinoLocalizations.delegate,
                    ],
                    supportedLocales:
                        AppLocalizations.delegate.supportedLocales,
                    home: Builder(
                      builder: (context) => Scaffold(
                        body: TextButton(
                          onPressed: () async {
                            selected = await BaseSheet.show<int>(
                              context,
                              scrollable: false,
                              builder: (_) => SearchableOptionList<int>(
                                items: List.generate(1000, (i) => i),
                                header: Text(
                                  language == LanguageEnum.arabic
                                      ? 'اختر البلد'
                                      : 'Choose a country',
                                ),
                                searchTerms: (i) => [
                                  'Country $i',
                                  'بلد $i',
                                  'عُمان $i',
                                ],
                                itemBuilder: (context, i) => ListTile(
                                  key: ValueKey('choice-$i'),
                                  title: Text('Country $i'),
                                  onTap: () => Navigator.of(context).pop(i),
                                ),
                              ),
                            );
                          },
                          child: const Text('Open'),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              await tester.tap(find.text('Open'));
              await tester.pumpAndSettle();
              expect(
                find.byKey(const ValueKey('choice-999')),
                findsNothing,
                reason: 'Large option lists should build lazily',
              );
              final search = find.byKey(const ValueKey('selection-search'));
              await tester.enterText(search, '  CoUnTrY 999 ');
              tester.view.viewInsets = FakeViewPadding(
                bottom: size.height * .4,
              );
              await tester.pumpAndSettle();
              expect(selected, isNull);
              expect(find.byKey(const ValueKey('choice-999')), findsOneWidget);
              await tester.enterText(search, 'no-such-country');
              await tester.pumpAndSettle();
              expect(find.byKey(const ValueKey('choice-999')), findsNothing);
              expect(
                find.text(
                  language == LanguageEnum.arabic
                      ? 'لا توجد خيارات مطابقة.'
                      : 'No matching options found.',
                ),
                findsOneWidget,
              );
              await tester.ensureVisible(find.byIcon(Icons.close));
              await tester.tap(find.byIcon(Icons.close));
              await tester.pumpAndSettle();
              expect(
                tester.widget<TextField>(search).controller!.text,
                isEmpty,
              );
              await tester.enterText(search, 'عمان 999');
              await tester.pumpAndSettle();
              FocusManager.instance.primaryFocus?.unfocus();
              tester.view.resetViewInsets();
              await tester.pumpAndSettle();
              final choice = find.byKey(const ValueKey('choice-999'));
              await tester.ensureVisible(choice);
              await tester.pumpAndSettle();
              await tester.tap(choice);
              await tester.pumpAndSettle();
              expect(selected, 999);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }
}
