import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/theme/app_radius.dart';
import 'package:one11_group/core/theme/app_theme.dart';
import 'package:one11_group/core/theme/dimensions.dart';
import 'package:one11_group/core/theme/typography_tokens.dart';
import 'package:one11_group/core/utils/ext/build_context_ext.dart';

void main() {
  test(
    'shared typography reconstructs representative audited Figma measurements',
    () {
      final audit =
          jsonDecode(
                File('docs/figma_typography_inventory.json').readAsStringSync(),
              )
              as Map<String, dynamic>;
      final scale =
          (jsonDecode(File('docs/design_tokens.json').readAsStringSync())
                  as Map<String, dynamic>)['mockup_scale']
              as num;
      final styles = (audit['styles'] as List).cast<Map<String, dynamic>>();
      for (final (id, token) in [
        ('31:6353', AppTypography.hero),
        ('27:5202', AppTypography.pageTitle),
        ('41:8805', AppTypography.body),
        ('27:5240', AppTypography.button),
      ]) {
        final source = styles.firstWhere(
          (s) => (s['sampleNodeIds'] as List).contains(id),
        );
        expect(token.fontSize! * scale, closeTo(source['size'] as num, 0.002));
        expect(token.fontWeight!.value, source['weight']);
        expect(
          token.fontSize! * token.height! * scale,
          closeTo((source['lineHeight'] as Map)['value'] as num, 0.002),
        );
        expect(
          token.letterSpacing! * scale,
          closeTo((source['letterSpacing'] as Map)['value'] as num, 0.002),
        );
      }
      // AUTO line height remains font-defined for field text.
      expect(AppTypography.input.height, isNull);
      expect(
        const TextStyle(height: 3).merge(AppTypography.input).height,
        isNull,
      );
    },
  );

  test(
    'layout tokens normalize content geometry and exclude phone shell radii',
    () {
      final manifest =
          jsonDecode(File('docs/design_tokens.json').readAsStringSync())
              as Map<String, dynamic>;
      final scale = manifest['mockup_scale'] as num;
      expect(366.8599853515625 / scale, closeTo(AppDimens.designWidth, 0.001));
      expect(795.330078125 / scale, closeTo(AppDimens.designHeight, 0.001));
      expect(20.536691665649414 / scale, closeTo(AppRadius.card, 0.001));
      expect(14.935775756835938 / scale, closeTo(AppRadius.field, 0.001));
      expect(13.068803787231445 / scale, closeTo(AppRadius.search, 0.001));
      expect(
        52.27521514892578 / scale,
        closeTo(AppDimens.fieldMinHeight, 0.001),
      );
    },
  );

  testWidgets(
    'theme uses Figma tokens while retaining Arabic family and neutral tracking',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      late BuildContext captured;
      Widget app(LanguageEnum language) => ScreenUtilInit(
        designSize: const Size(AppDimens.designWidth, AppDimens.designHeight),
        builder: (context, child) => MaterialApp(
          theme: AppTheme.provideThemeData(
            language: language,
            brightness: Brightness.light,
          ),
          home: Builder(
            builder: (context) {
              captured = context;
              return const Scaffold(body: Text('Typography'));
            },
          ),
        ),
      );
      await tester.pumpWidget(app(LanguageEnum.english));
      await tester.pumpAndSettle();
      expect(captured.headlineSmall?.fontSize, closeTo(26, 0.001));
      expect(captured.headlineSmall?.height, 1.25);
      expect(captured.headlineSmall?.fontWeight, FontWeight.w700);
      expect(captured.bodyMedium?.fontWeight, FontWeight.w300);
      expect(captured.bodyMedium?.letterSpacing, closeTo(-0.08, 0.001));
      expect(captured.headings.heading2.fontFamily, 'Poppins');
      expect(captured.textStyles.input.height, isNull);
      expect(captured.textStyles.input.fontSize, closeTo(16, 0.001));
      expect(captured.dimens.spacing14, 14);
      await tester.pumpWidget(app(LanguageEnum.arabic));
      await tester.pumpAndSettle();
      expect(captured.bodyMedium?.fontFamily, 'Nunito');
      expect(captured.bodyMedium?.letterSpacing, 0);
      expect(captured.headings.heading2.letterSpacing, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
