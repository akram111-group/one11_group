import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:one11_group/core/data/models/enum/languages_enum.dart';
import 'package:one11_group/core/data/models/session_tokens.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/core/presentation/routes/app_router.dart';
import 'package:one11_group/core/presentation/widgets/base_error_widget.dart';
import 'package:one11_group/features/payments/data/repositories/design_payments_repository.dart';
import 'package:one11_group/features/payments/domain/entities/invoice.dart';
import 'package:one11_group/features/payments/domain/repositories/payments_repository.dart';
import 'package:one11_group/injection.dart';
import '../integration_test/fixtures/account_fixture.dart';
import 'helpers/auth_harness.dart';

class PaymentsSpy extends DesignPaymentsRepository {
  int listCalls = 0, detailCalls = 0;
  Failure? listFailure, detailFailure;
  Completer<Either<Failure, List<Invoice>>>? listResponse;
  Completer<Either<Failure, Invoice>>? detailResponse;
  @override
  Future<Either<Failure, List<Invoice>>> getInvoices({
    String? applicationId,
  }) async {
    listCalls++;
    if (listResponse != null) return listResponse!.future;
    if (listFailure != null) return Left(listFailure!);
    return super.getInvoices(applicationId: applicationId);
  }

  @override
  Future<Either<Failure, Invoice>> getInvoice(String id) async {
    detailCalls++;
    if (detailResponse != null) return detailResponse!.future;
    if (detailFailure != null) return Left(detailFailure!);
    return super.getInvoice(id);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAuthFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: '111 Group',
      packageName: 'test',
      version: '1',
      buildNumber: '1',
      buildSignature: '',
    );
  });
  tearDown(resetInjection);
  Future<PaymentsSpy> open(
    WidgetTester tester, {
    bool guest = false,
    bool detail = false,
    String invoiceId = 'INV-2041-02',
    String? applicationId,
    LanguageEnum language = LanguageEnum.english,
    ThemeMode theme = ThemeMode.light,
    PaymentsSpy? repository,
  }) async {
    final repo = repository ?? PaymentsSpy();
    await pumpAuthApp(
      tester,
      route: detail
          ? PaymentDetailRoute(invoiceId: invoiceId)
          : HomeRoute(
              children: [
                AccountRoute(
                  children: [
                    const AccountOverviewRoute(),
                    PaymentsRoute(applicationId: applicationId),
                  ],
                ),
              ],
            ),
      language: language,
      theme: theme,
      afterInjection: () async {
        await AccountDesignFixture.install();
        await getIt.unregister<PaymentsRepository>();
        getIt.registerSingleton<PaymentsRepository>(repo);
        if (!guest) {
          await getIt<AuthCubit>().signIn(
            const SessionTokens(accessToken: 'payments-test-only'),
          );
        }
      },
      settleRoute: repo.listResponse == null && repo.detailResponse == null,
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

  testWidgets('search and status filters combine and clear restores results', (
    tester,
  ) async {
    await open(tester);
    expect(find.byKey(const ValueKey('invoice-INV-2041-02')), findsOneWidget);
    expect(find.byKey(const ValueKey('invoice-INV-1987-01')), findsOneWidget);
    await tap(tester, 'payments-filter-paid');
    expect(find.byKey(const ValueKey('invoice-INV-2041-02')), findsNothing);
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('payments-search')),
        matching: find.byType(TextField),
      ),
      'attestation',
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('invoice-INV-1987-01')), findsOneWidget);
    expect(find.byKey(const ValueKey('invoice-INV-2041-01')), findsNothing);
    await tap(tester, 'payments-clear-search');
    expect(find.byKey(const ValueKey('invoice-INV-2041-01')), findsOneWidget);
    await tap(tester, 'payments-filter-all');
    expect(find.byKey(const ValueKey('invoice-INV-2041-02')), findsOneWidget);
  });
  testWidgets('opening an invoice preserves filter and source totals', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'payments-filter-due');
    await tap(tester, 'invoice-INV-2041-02');
    expect(find.text('AED 27,500'), findsNWidgets(2));
    expect(find.text('AED 26,190'), findsOneWidget);
    expect(find.text('AED 1,310'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-navigation-bar')), findsNothing);
    await tap(tester, 'payments-back');
    expect(find.byKey(const ValueKey('invoice-INV-2041-02')), findsOneWidget);
    expect(find.byKey(const ValueKey('invoice-INV-2041-03')), findsNothing);
  });
  testWidgets(
    'Pay and PDF clearly report pending services without changing status',
    (tester) async {
      final repo = await open(tester, detail: true);
      await tap(tester, 'payment-pay');
      expect(
        find.text(
          'Secure checkout will be available once the payment service is connected.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tap(tester, 'payments-pdf');
      expect(
        find.text(
          'Invoice PDF download will be available once the invoice service is connected.',
        ),
        findsOneWidget,
      );
      expect(find.text('Due'), findsOneWidget);
      expect(repo.detailCalls, 1);
    },
  );
  testWidgets('paid invoice has no Pay action or invented breakdown', (
    tester,
  ) async {
    await open(tester, detail: true, invoiceId: 'INV-1987-01');
    expect(find.byKey(const ValueKey('payment-pay')), findsNothing);
    expect(find.text('Attestation, 3 documents'), findsOneWidget);
    expect(find.text('AED 1,310'), findsNothing);
    expect(
      find.text('The fee breakdown will appear here when available.'),
      findsOneWidget,
    );
  });
  testWidgets('invoice application opens the matching application', (
    tester,
  ) async {
    await open(tester, detail: true);
    await tap(tester, 'payment-application');
    expect(
      find.byKey(const ValueKey('application-detail-screen')),
      findsOneWidget,
    );
    expect(find.text('Citizenship by Investment'), findsOneWidget);
    expect(find.text('CBI-2041'), findsNWidgets(2));
  });
  testWidgets('fees link shows only invoices for the selected application', (
    tester,
  ) async {
    await open(tester, detail: true);
    await tap(tester, 'payment-application');
    await tap(tester, 'application-fees');
    expect(find.byKey(const ValueKey('payments-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('invoice-INV-1987-01')), findsNothing);
    expect(find.byKey(const ValueKey('invoice-INV-2041-02')), findsOneWidget);
  });
  testWidgets('Back returns to Account and its Payments entry opens the list', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'payments-back');
    expect(find.byKey(const ValueKey('account-screen')), findsOneWidget);
    await tap(tester, 'account-row-payments');
    expect(find.byKey(const ValueKey('payments-screen')), findsOneWidget);
    await tap(tester, 'home-nav-home');
    await tap(tester, 'home-nav-account');
    expect(find.byKey(const ValueKey('account-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('payments-screen')), findsNothing);
    await tap(tester, 'account-row-payments');
    expect(find.byKey(const ValueKey('payments-screen')), findsOneWidget);
    await tap(tester, 'home-nav-account');
    expect(find.byKey(const ValueKey('account-screen')), findsOneWidget);
    expect(find.byKey(const ValueKey('payments-screen')), findsNothing);
  });
  testWidgets('guests cannot request invoices through guarded routes', (
    tester,
  ) async {
    final repo = await open(tester, guest: true);
    expect(repo.listCalls, 0);
    expect(repo.detailCalls, 0);
    expect(find.byKey(const ValueKey('payments-screen')), findsNothing);
  });
  testWidgets('sign out discards delayed private detail response', (
    tester,
  ) async {
    final repo = PaymentsSpy()..detailResponse = Completer();
    await open(tester, detail: true, repository: repo);
    await getIt<AuthCubit>().signOut();
    await tester.pumpAndSettle();
    repo.detailResponse!.complete(
      await DesignPaymentsRepository().getInvoice('INV-2041-02'),
    );
    await tester.pumpAndSettle();
    expect(find.text('AED 27,500'), findsNothing);
    expect(find.byKey(const ValueKey('payment-pay')), findsNothing);
    expect(find.text('Sign in to view your payments.'), findsOneWidget);
  });
  testWidgets(
    'list failure retries and unknown invoice never displays another invoice',
    (tester) async {
      final repo = PaymentsSpy()
        ..listFailure = const ServerFailure(
          errorCode: ServerErrorCode.noInternetConnection,
        );
      await open(tester, repository: repo);
      expect(find.byType(BaseErrorWidget), findsOneWidget);
      repo.listFailure = null;
      final retry = find.descendant(
        of: find.byType(BaseErrorWidget),
        matching: find.byType(ElevatedButton),
      );
      await Scrollable.ensureVisible(tester.element(retry));
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('invoice-INV-2041-02')), findsOneWidget);
      unawaited(
        getIt<AppRouter>().push(PaymentDetailRoute(invoiceId: 'missing')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BaseErrorWidget), findsOneWidget);
      expect(find.byKey(const ValueKey('payment-pay')), findsNothing);
    },
  );
  for (final size in [
    const Size(280, 653),
    const Size(320, 568),
    const Size(393, 852),
    const Size(430, 932),
    const Size(852, 393),
    const Size(768, 1024),
    const Size(568, 320),
  ]) {
    for (final language in LanguageEnum.values) {
      for (final theme in [ThemeMode.light, ThemeMode.dark]) {
        for (final scale in [1.0, 1.5, 2.0, 3.0]) {
          for (final detail in [false, true]) {
            testWidgets(
              'Payments responsive $size ${language.name} $theme scale $scale detail $detail',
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
                          detail ? 'payment-detail-screen' : 'payments-screen',
                        ),
                      ),
                      matching: find.byType(Scrollable),
                    )
                    .first;
                final position = tester.state<ScrollableState>(scroll).position;
                position.jumpTo(position.maxScrollExtent);
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
                if (detail) {
                  expect(
                    find.byKey(const ValueKey('payment-pay')).hitTestable(),
                    findsOneWidget,
                  );
                  final last = find
                      .textContaining(
                        language == LanguageEnum.english
                            ? 'AED 27,500'
                            : '27,500',
                      )
                      .last;
                  if (last.evaluate().isNotEmpty) {
                    expect(
                      tester.getRect(last).bottom,
                      lessThanOrEqualTo(
                        tester
                            .getRect(find.byKey(const ValueKey('payment-pay')))
                            .top,
                      ),
                    );
                  }
                } else {
                  expect(
                    find.byKey(const ValueKey('invoice-INV-1987-01')),
                    findsOneWidget,
                  );
                }
              },
            );
          }
        }
      }
    }
  }
}
