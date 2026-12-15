import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/dropdowns/base_reactive_drop_down.dart';
import 'package:one11_group/core/utils/forms/formatters/latin_digits_input_formatter.dart';
import 'package:one11_group/features/auth/domain/entities/dialing_country.dart';
import 'package:one11_group/injection.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'helpers/auth_harness.dart';

void main() {
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(resetInjection);

  test(
    'phone digit normalization preserves selection and composing offsets',
    () {
      const input = TextEditingValue(
        text: '٠١٢۳۴۵٦۷٨٩',
        selection: TextSelection(baseOffset: 2, extentOffset: 8),
        composing: TextRange(start: 2, end: 4),
      );
      final result = const LatinDigitsInputFormatter().formatEditUpdate(
        TextEditingValue.empty,
        input,
      );
      expect(result.text, '0123456789');
      expect(result.selection, input.selection);
      expect(result.composing, input.composing);
    },
  );

  for (final screen in <({PageRouteInfo route, String prefix})>[
    (route: SignInRoute(), prefix: 'sign-in'),
    (route: CreateAccountRoute(), prefix: 'create-account'),
    (route: UaePassSignUpRoute(), prefix: 'uae-pass'),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets(
          'credential fields stay LTR ${screen.prefix} $language $theme',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(393, 852);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(tester.view.resetPhysicalSize);
            await pumpAuthApp(
              tester,
              route: screen.route,
              language: language,
              theme: theme,
            );
            Finder editable(String suffix) => find.descendant(
              of: find.byKey(ValueKey('${screen.prefix}-$suffix')),
              matching: find.byType(EditableText),
            );
            void expectLtr(Finder finder) {
              final input = tester.widget<EditableText>(finder);
              expect(input.textDirection, TextDirection.ltr);
              expect(input.textAlign, TextAlign.left);
              expect(
                Directionality.of(tester.element(finder)),
                TextDirection.ltr,
              );
            }

            final phone = editable('phone');
            expectLtr(phone);
            final country = find.byType(BaseReactiveDropDown<DialingCountry>);
            expect(
              tester.getRect(country).left,
              lessThan(tester.getRect(phone).left),
            );
            await tester.ensureVisible(phone);
            await tester.enterText(phone, '٥٠١۲۳٤٥٦٧');
            expect(
              tester.widget<EditableText>(phone).controller.text,
              '501234567',
            );
            final password = editable('password');
            expectLtr(password);
            await tester.ensureVisible(password);
            await tester.enterText(password, 'Az12@sample');
            final visibility = find.descendant(
              of: find.byKey(ValueKey('${screen.prefix}-password')),
              matching: find.byType(IconButton),
            );
            expect(
              tester.getCenter(visibility).dx,
              greaterThan(tester.getCenter(password).dx),
            );
            await tester.ensureVisible(visibility);
            await tester.tap(visibility);
            await tester.pumpAndSettle();
            expectLtr(password);
            expect(tester.widget<EditableText>(password).obscureText, isFalse);
            expect(
              tester.widget<EditableText>(password).controller.text,
              'Az12@sample',
            );
            if (screen.prefix == 'sign-in') {
              FocusManager.instance.primaryFocus?.unfocus();
              final toggle = find.byKey(const ValueKey('sign-in-toggle-mode'));
              await tester.ensureVisible(toggle);
              await tester.tap(toggle);
              await tester.pumpAndSettle();
            }
            final email = editable('email');
            expectLtr(email);
            await tester.ensureVisible(email);
            await tester.enterText(email, 'name+tag@example.com');
            expect(
              tester.widget<EditableText>(email).controller.text,
              'name+tag@example.com',
            );
            if (screen.prefix == 'uae-pass') {
              expectLtr(editable('confirm-password'));
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
