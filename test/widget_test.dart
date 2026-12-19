import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  testWidgets('app resolves its initial route and localized welcome', (
    tester,
  ) async {
    await configureInjection('dev');
    addTearDown(resetInjection);
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('One11 Group'), findsOneWidget);
    expect(find.text('Your second home\nstarts here.'), findsOneWidget);
  });
}
