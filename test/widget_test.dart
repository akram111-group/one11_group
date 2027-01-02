import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/injection.dart';
import 'package:one11_group/src/app.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/data/utils/storage/token_storage.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_bloc.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });
  testWidgets('app restores a saved session at startup', (tester) async {
    await configureInjection('dev');
    await getIt<TokenStorage>().save(
      const SessionTokens(accessToken: 'startup-test-session'),
    );
    await tester.runAsync(resetInjection);
    await configureInjection('dev');
    addTearDown(resetInjection);
    expect(getIt<AuthBloc>().state, AuthStatus.unknown);
    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();
    expect(getIt<AuthBloc>().state, AuthStatus.authenticated);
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
