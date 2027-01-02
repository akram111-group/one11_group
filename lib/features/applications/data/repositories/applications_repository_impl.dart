import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/repositories/applications_repository.dart';
import '../datasources/applications_remote_datasource.dart';
import '../models/application_items.dart';
import '../models/application_progress.dart';
import '../models/programme_tasks.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../account/domain/repositories/account_repository.dart';
import '../../domain/entities/application.dart';

@LazySingleton(as: ApplicationsRepository)
class ApplicationsRepositoryImpl extends BaseRepositoryImpl
    implements ApplicationsRepository {
  ApplicationsRepositoryImpl(this.remote, this.account, this.auth);
  final ApplicationsRemoteDataSource remote;
  final AccountRepository account;
  final AuthBloc auth;
  @override
  Future<Either<Failure, List<ApplicationRecord>>> getApplications() async {
    if (auth.state != AuthStatus.authenticated) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.unauthenticated),
      );
    }
    final revision = auth.revision;
    final result = await account.getOverview();
    return result.fold((failure) async => Left(failure), (profile) async {
      if (revision != auth.revision) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      // The general listing can return staff-wide results for non-client roles.
      if (profile.userId == null || !profile.roles.contains('Client')) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.forbidden));
      }
      return request(() async {
        final data = row(
          apiBody(
            await remote.applications({
              AuthInterceptor.expectedRevision: revision,
            }),
          ),
        );
        if (auth.revision != revision) {
          throw const FormatException('Session changed');
        }
        final clients = rows(data['data']);
        if (clients.isEmpty) return <ApplicationRecord>[];
        if (clients.length != 1 ||
            positiveId(clients.first['id']) != profile.userId) {
          throw const FormatException('Unexpected application owner');
        }
        final client = clients.single;
        final owner = ApplicationOwner(
          profile.userId.toString(),
          profile.name,
          profile.name,
        );
        final result = <String, ApplicationRecord>{};
        for (final link in rows(
          client['applicationUsers'] ?? client['application_users'],
        )) {
          if (link['user_id'] != null &&
              positiveId(link['user_id']) != profile.userId) {
            throw const FormatException('Invalid link');
          }
          if (link['application'] == null || link['deleted_at'] != null) {
            continue;
          }
          final data = row(link['application']);
          if (data['deleted_at'] != null) continue;
          final record = _parse(data, owner);
          result[record.id] = record;
        }
        return List<ApplicationRecord>.unmodifiable(result.values);
      });
    });
  }

  Future<Either<Failure, T>> _forClientApplication<T>(
    String id,
    Future<T> Function(ApplicationRecord selected, Map<String, dynamic> session)
    load,
  ) async {
    final revision = auth.revision;
    final owned = await getApplications();
    return owned.fold((f) async => Left(f), (records) async {
      final selected = records.where((e) => e.id == id).firstOrNull;
      if (selected == null || revision != auth.revision) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.notFound));
      }
      return request(() async {
        final result = await load(selected, {
          AuthInterceptor.expectedRevision: revision,
        });
        if (auth.revision != revision) {
          throw const FormatException('Session changed');
        }
        return result;
      });
    });
  }

  @override
  Future<Either<Failure, ApplicationRecord>> getApplication(
    String id, {
    String? familyRoot,
  }) => _forClientApplication(familyRoot ?? id, (selected, session) async {
    final body = row(
      apiBody(await remote.detail(positiveId(selected.id), session)),
    );
    final data = body['data'];
    final items = data is List ? rows(data) : [row(data)];
    final root = items
        .where(
          (r) => r['id'].toString() == selected.id && r['deleted_at'] == null,
        )
        .singleOrNull;
    if (root == null) {
      throw const FormatException('Missing or duplicate application');
    }
    final reference = stringField(root['app_main_id']?.toString());
    final family =
        reference.isNotEmpty &&
        root['app_type'] == 'family' &&
        root['isMainApp'].toString() == '1';
    // Only trust members returned alongside the verified primary applicant.
    final eligible = <String, ApiRow>{selected.id: root};
    if (family) {
      for (final other in items) {
        if (other['deleted_at'] != null ||
            other['app_type'] != 'family' ||
            other['app_main_id']?.toString() != reference ||
            other['isMainApp'].toString() != '0') {
          continue;
        }
        final key = positiveId(other['id']).toString();
        if (eligible.containsKey(key)) {
          throw const FormatException('Duplicate member');
        }
        eligible[key] = other;
      }
    }
    final item = eligible[id];
    if (item == null) throw const FormatException('Member unavailable');
    final rootId = selected.id == id ? null : selected.id;
    final members = <ApplicationMember>[
      if (eligible.length > 1)
        for (final entry in eligible.entries)
          (
            id: entry.key,
            reference: stringField(
              entry.value['app_sub_id']?.toString(),
              entry.key,
            ),
            name: [
              stringField(entry.value['fname']),
              stringField(entry.value['lname']),
            ].join(' ').trim(),
          ),
    ];
    // A failed task read must not hide the application's documents or status.
    final progress = await request(
      () async => releasedApplicationPages(
        apiBody(await remote.tasks(positiveId(id), session)),
        positiveId(id),
        familyRoot: rootId,
      ),
    );
    final released = progress.fold<ReleasedPages>(
      (_) => ReleasedPages(),
      (data) => data,
    );
    final stages = released.pages;
    // Only follow forms on released, non-financial stages. Bound parallel reads.
    final pending = [
      for (final (i, stage) in stages.indexed)
        if (stage.programme != null) i,
    ];
    while (pending.isNotEmpty) {
      final batch = pending.take(3).toList();
      pending.removeRange(0, batch.length);
      await Future.wait(
        batch.map((i) async {
          final stage = stages[i];
          final form = stage.programme!;
          final loaded = await request(() async {
            final data = apiBody(
              await remote.programmeQuestions(
                form.formId,
                form.stageId,
                session,
              ),
            );
            if (data == null) throw const FormatException('Missing programme');
            return programmeStage(stage, data, id, rootId);
          });
          stages[i] = loaded.fold<ApplicationStage>(
            (_) => programmeStage(stage, null, id, rootId),
            (value) => value,
          );
        }),
      );
    }
    return _parse(
      item,
      selected.owner,
      fallbackApplicant: rootId == null ? selected.applicantName : null,
      stages: released.toStages(),
      progressUnavailable: progress.isLeft(),
      documents: applicationDocuments(item, familyRoot: rootId),
      familyRoot: rootId,
      members: List.unmodifiable(members),
      visits: _visits(item),
    );
  });

  @override
  Future<Either<Failure, List<ApplicationFee>>> getFees(String applicationId) =>
      _forClientApplication(applicationId, (selected, session) async {
        final body = apiBody(await remote.payments(session));
        return applicationFees(body, positiveId(selected.id));
      });

  List<ApplicationVisit> _visits(ApiRow item) {
    final raw = item['appointments'];
    if (raw is! List) return const [];
    final visits = <int, ApplicationVisit>{};
    for (final visit in raw.whereType<ApiRow>()) {
      if (visit['deleted_at'] != null ||
          (visit['application_id'] != null &&
              visit['application_id'].toString() != item['id'].toString())) {
        continue;
      }
      final id = int.tryParse('${visit['id']}');
      final date = stringField(visit['date']);
      final time = stringField(visit['time']);
      if (id == null ||
          id < 1 ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(date) ||
          !RegExp(r'^(?:[01]\d|2[0-3]):[0-5]\d(?::[0-5]\d)?$').hasMatch(time)) {
        continue;
      }
      final start = DateTime.tryParse('${date}T${time}Z');
      if (start == null || !start.toIso8601String().startsWith(date)) continue;
      visits[id] = (id: id, start: start, status: stringField(visit['status']));
    }
    return List.unmodifiable(
      visits.values.toList()..sort((a, b) => b.start.compareTo(a.start)),
    );
  }

  ApplicationRecord _parse(
    ApiRow data,
    ApplicationOwner owner, {
    String? fallbackApplicant,
    List<ApplicationDocument> documents = const [],
    List<ApplicationStage> stages = const [],
    bool progressUnavailable = false,
    String? familyRoot,
    List<ApplicationMember> members = const [],
    List<ApplicationVisit> visits = const [],
  }) {
    final id = positiveId(data['id']).toString();
    final reference = stringField(
      data['app_sub_id'],
      stringField(data['app_main_id']?.toString(), id),
    );
    final service = data['service'] == null
        ? <String, dynamic>{}
        : row(data['service']);
    final title = stringField(service['en_name'], reference);
    final program = data['program'] == null
        ? <String, dynamic>{}
        : row(data['program']);
    final name = [
      stringField(data['fname']),
      stringField(data['lname']),
    ].join(' ').trim();
    final created = DateTime.parse(
      requiredText(data['created_at']).split('T').first.split(' ').first,
    );
    final type = stringField(data['app_type']);
    final (en, ar) = switch (type.toLowerCase()) {
      'indiv' || 'individual' => ('Individual', 'فردي'),
      'family' => ('Family', 'عائلي'),
      _ => (type, type),
    };
    final programme = stringField(
      program['country_name'],
      stringField(program['en_country_name']),
    );
    final status = switch (stringField(data['status']).toLowerCase()) {
      'pending' => ApplicationStatus.submitted,
      'approved' ||
      'underreview' ||
      'inprogress' => ApplicationStatus.inProgress,
      'unapprove' => ApplicationStatus.rejected,
      'completed' => ApplicationStatus.completed,
      _ => ApplicationStatus.unknown,
    };
    final comment = status == ApplicationStatus.rejected
        ? plainText(data['comment'])
        : '';
    return ApplicationRecord(
      id: id,
      reference: reference,
      familyRoot: familyRoot,
      members: members,
      visits: visits,
      deletionPending: stringField(data['request_deletion_at']).isNotEmpty,
      documents: documents,
      stages: stages,
      progressUnavailable: progressUnavailable,
      title: title,
      arabicTitle: stringField(service['ar_name'], title),
      owner: owner,
      applicantName: name.isEmpty ? fallbackApplicant : name,
      submitted: DateTime.utc(created.year, created.month, created.day),
      type: [programme, en].where((s) => s.isNotEmpty).join(' · '),
      arabicType: [
        stringField(program['ar_country_name'], programme),
        ar,
      ].where((s) => s.isNotEmpty).join(' · '),
      note: comment,
      arabicNote: comment,
      status: status,
    );
  }
}
