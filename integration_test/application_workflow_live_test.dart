import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/utils/api_fields.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/data/utils/network/interceptor/auth_interceptor.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/features/account/domain/repositories/account_repository.dart';
import 'package:one11_group/features/applications/domain/repositories/applications_repository.dart';
import 'package:one11_group/injection.dart';

/// Opt-in, read-only comparison of the first owned dev application's API data
/// and the mobile models. Never logs identifiers, document links or amounts.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('RUN_APPLICATION_WORKFLOW_READS');
  testWidgets(
    'signed-in client application reads and available stages',
    (tester) async {
      expect(appFlavor, 'dev');
      await configureInjection('dev');
      addTearDown(resetInjection);
      const base = 'https://app111.mutant.ae/api/';
      expect(getIt<Configuration>().baseUrl, base);
      final auth = getIt<AuthCubit>();
      await auth.restore();
      expect(auth.state, AuthStatus.authenticated);
      final revision = auth.revision;
      final dio = getIt<Dio>();
      final allowed = {'profile'};
      final statuses = <String, int?>{};
      int? documentRows, feeRows;
      String? detailPath;
      String? selected;
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            if (r.method != 'GET' ||
                !allowed.contains(r.path) ||
                r.uri.toString() != '$base${r.path}' ||
                auth.revision != revision ||
                auth.state != AuthStatus.authenticated ||
                r.headers['Authorization'] == null) {
              return h.reject(
                DioException(requestOptions: r, type: DioExceptionType.cancel),
              );
            }
            r.followRedirects = false;
            h.next(r);
          },
          onResponse: (r, h) {
            final path = r.requestOptions.path;
            statuses[path] = r.statusCode;
            final body = r.data;
            final data = body is Map ? body['data'] : null;
            if (path == detailPath) {
              final list = data is List ? data : [data];
              for (final item in list.whereType<Map>()) {
                if (item['id'].toString() != selected) continue;
                final docs =
                    item['application_documents'] ??
                    item['applicationDocuments'];
                if (docs is List) documentRows = docs.length;
              }
            }
            if (path == 'payments' && data is List) {
              feeRows = data
                  .whereType<Map>()
                  .where((s) => s['application_id'].toString() == selected)
                  .length;
            }
            h.next(r);
          },
        ),
      );
      final profile = (await getIt<AccountRepository>().getOverview())
          .getOrElse(() => fail('Profile failed'));
      expect(
        profile.roles.length == 1 &&
            profile.roles.contains('Client') &&
            profile.userId != null,
        isTrue,
        reason: 'Use a Client-only development profile.',
      );
      allowed.add('applications');
      final repo = getIt<ApplicationsRepository>();
      final apps = (await repo.getApplications()).getOrElse(
        () => fail('Applications failed'),
      );
      debugPrint('Application QA owned=${apps.length}');
      if (apps.isEmpty) return;
      final id = positiveId(apps.first.id);
      selected = id.toString();
      detailPath = 'applications/$id';
      allowed.addAll([detailPath, 'whitepages/$id']);
      final detail = (await repo.getApplication(
        selected,
      )).getOrElse(() => fail('Owned detail failed'));
      expect(detail.id == selected, isTrue);
      debugPrint(
        'Application QA detail=${statuses[detailPath]} rawDocuments=${documentRows ?? "missing"} mobileDocuments=${detail.documents.length} mobileStages=${detail.stages.length}',
      );
      allowed.add('payments');
      final fees = (await repo.getFees(
        selected,
      )).getOrElse(() => fail('Fees failed'));
      debugPrint(
        'Application QA payments=${statuses["payments"]} matchingPaymentStages=${feeRows ?? "missing"} mobileFees=${fees.length}',
      );
      expect(detail.progressUnavailable, isFalse);
      // Check the raw client task count independently of the mobile parser.
      // Only query stages scoped to the same client and validated application.
      final problems = <String>[];
      for (final path in ['whitepages/$id', 'invoice-proposals']) {
        allowed.add(path);
        final tasks = path.startsWith('whitepages/');
        final label = tasks ? 'tasks' : 'invoices';
        try {
          final response = await dio.get<dynamic>(
            path,
            options: Options(
              extra: {
                AuthInterceptor.requiresAuth: true,
                AuthInterceptor.expectedRevision: revision,
              },
            ),
          );
          if (response.statusCode != 200) throw const FormatException();
          final data = row(response.data)['data'];
          if (tasks && positiveId(row(data)['id']) != id) {
            throw const FormatException();
          }
          final stages = rows(tasks ? row(data)['whitepages'] : data).where(
            (s) =>
                s['application_id'].toString() == selected &&
                s['deleted_at'] == null &&
                const [1, '1', true].contains(s['is_submitted_to_client']) &&
                (tasks || const [1, '1', true].contains(s['is_invoice'])),
          );
          debugPrint(
            'Application QA $label=${response.statusCode} matchingStages=${stages.length}',
          );
        } on DioException catch (e) {
          problems.add('$label HTTP ${e.response?.statusCode ?? e.type.name}');
        } on FormatException {
          problems.add('$label unexpected response shape');
        }
      }
      expect(auth.revision, revision);
      expect(statuses[detailPath], 200);
      expect(statuses['payments'], 200);
      if (documentRows == 0) expect(detail.documents, isEmpty);
      if (feeRows == 0) expect(fees, isEmpty);
      expect(problems, isEmpty);
    },
    skip: !enabled,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
