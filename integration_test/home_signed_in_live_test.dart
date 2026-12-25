import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:one11_group/core/data/utils/configuration.dart';
import 'package:one11_group/core/presentation/blocs/auth/auth_cubit.dart';
import 'package:one11_group/features/applications/domain/repositories/applications_repository.dart';
import 'package:one11_group/features/appointments/domain/repositories/appointments_repository.dart';
import 'package:one11_group/features/community/domain/repositories/community_browse_repository.dart';
import 'package:one11_group/features/community/domain/repositories/community_repository.dart';
import 'package:one11_group/features/home/domain/repositories/home_repository.dart';
import 'package:one11_group/injection.dart';

/// Opt-in dev check using the simulator's existing, unlocked One11 session.
/// Reports only counts. Does not create an account, join a community, or book.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('RUN_SIGNED_HOME_READS');
  const checkApplications = bool.fromEnvironment(
    'RUN_SIGNED_APPLICATION_READS',
  );
  testWidgets(
    'dev Home, Community and Calendar with an authorized session',
    (tester) async {
      expect(appFlavor, 'dev');
      await configureInjection('dev');
      addTearDown(resetInjection);
      const base = 'https://app111.mutant.ae/api/';
      expect(getIt<Configuration>().baseUrl, base);
      final auth = getIt<AuthCubit>();
      await auth.restore();
      expect(
        auth.state,
        AuthStatus.authenticated,
        reason: 'Sign in to the dev build first.',
      );
      final revision = auth.revision;
      final dio = getIt<Dio>();
      final allowed = {
        if (checkApplications) 'applications',
        'services',
        'profile',
        'calendar',
        'appointment-details',
        'user-community/browse',
        'user-community/nationalities',
        'user-community/communities',
      };
      final reads = <String>{};
      dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            if (request.method != 'GET' ||
                !allowed.contains(request.path) ||
                request.uri.origin != Uri.parse(base).origin ||
                request.uri.path != '/api/${request.path}' ||
                auth.revision != revision ||
                request.headers['Authorization'] == null) {
              return handler.reject(DioException(requestOptions: request));
            }
            reads.add(request.path);
            handler.next(request);
          },
        ),
      );
      final guest = Dio(
        BaseOptions(
          baseUrl: base,
          followRedirects: false,
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 20),
          headers: {'Accept': 'application/json'},
        ),
      );
      addTearDown(() => guest.close(force: true));
      Future<Set<int>> serviceIds(Dio client, {int? limit}) async {
        final response = await client.get<Map<String, dynamic>>(
          'services',
          queryParameters: {
            'quick_access': 1,
            // Keep this file parseable by the project's build_runner analyzer.
            // ignore: use_null_aware_elements
            if (limit != null) 'limit': limit,
            'fresh': 1,
          },
        );
        expect(response.statusCode, 200);
        final ids = (response.data!['services'] as List)
            .map((r) => r['id'] as int)
            .toSet();
        expect(ids, isNotEmpty);
        return ids;
      }

      final public = await serviceIds(guest, limit: 4);
      final home = await getIt<HomeRepository>().getOverview(fresh: true);
      final community = await getIt<CommunityBrowseRepository>().getOverview();
      final calendar = getIt<AppointmentsRepository>();
      final events = await calendar.getList(refresh: true);
      final failures = <String>[];
      home.fold((_) => failures.add('Quick Access'), (overview) {
        final signed = overview.services.map((s) => s.id).toSet();
        if (signed.isEmpty) failures.add('Empty signed-in Quick Access');
        debugPrint(
          'Quick Access guest=${public.length} signed=${signed.length} signed-only=${signed.difference(public).length}',
        );
      });
      final guestAll = await serviceIds(guest);
      final signedAll = await serviceIds(dio);
      debugPrint(
        'Quick Access without limit guest=${guestAll.length} signed=${signedAll.length} signed-only=${signedAll.difference(guestAll).length}',
      );
      final setup = await getIt<CommunityRepository>().getSetup();
      setup.fold((_) => failures.add('Community setup'), (form) {
        if (form.nationalities.isEmpty) {
          failures.add('Empty nationality selector');
        }
        debugPrint(
          'Community setup nationalities=${form.nationalities.length} choices=${form.communities.length}',
        );
      });
      community.fold((_) => failures.add('Community'), (c) {
        debugPrint(
          'Community available=${c.communities.length} joined=${c.joinedIds.length} active=${c.activeId != null}',
        );
      });
      await events.fold<Future<void>>((_) async => failures.add('Calendar'), (
        items,
      ) async {
        final linked = items.where((item) => item.linked).firstOrNull;
        debugPrint(
          'Calendar events=${items.length} linked detail available=${linked != null}',
        );
        if (linked != null && (await calendar.getDetails(linked)).isLeft()) {
          failures.add('Linked appointment detail');
        }
      });
      if (checkApplications) {
        final repository = getIt<ApplicationsRepository>();
        final records = await repository.getApplications();
        await records.fold<Future<void>>(
          (_) async => failures.add('Client applications'),
          (items) async {
            debugPrint('Client applications count=${items.length}');
            if (items.isEmpty) return;
            final id = items.first.id;
            allowed.addAll(['applications/$id', 'whitepages/$id', 'payments']);
            final detail = await repository.getApplication(id);
            detail.fold(
              (_) => failures.add('Application detail'),
              (item) => debugPrint(
                'Application documents count=${item.documents.length}',
              ),
            );
            final fees = await repository.getFees(id);
            fees.fold(
              (_) => failures.add('Application fees'),
              (items) => debugPrint('Application fees count=${items.length}'),
            );
          },
        );
      }
      expect(auth.revision, revision);
      expect(failures, isEmpty);
      expect(
        reads,
        containsAll([
          'services',
          'profile',
          'calendar',
          'user-community/browse',
        ]),
      );
    },
    skip: !enabled,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
