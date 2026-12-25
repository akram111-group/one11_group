import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/repositories/applications_repository.dart';
import '../datasources/applications_remote_datasource.dart';
import '../models/application_items.dart';
import '../models/application_progress.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../account/domain/repositories/account_repository.dart';
import '../../domain/entities/application.dart';

@LazySingleton(as: ApplicationsRepository)
class ApplicationsRepositoryImpl extends BaseRepositoryImpl
    implements ApplicationsRepository {
  ApplicationsRepositoryImpl(this.remote, this.account, this.auth);
  final ApplicationsRemoteDataSource remote;
  final AccountRepository account;
  final AuthCubit auth;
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
          final record = _parse(data, profile.name);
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
    String id,
  ) => _forClientApplication(id, (selected, session) async {
    final body = row(apiBody(await remote.detail(positiveId(id), session)));
    // The family endpoint returns multiple members. Keep only the requested row.
    final data = body['data'];
    final matches = (data is List ? rows(data) : [row(data)]).where(
      (item) => item['id'].toString() == id && item['deleted_at'] == null,
    );
    if (matches.length != 1) {
      throw const FormatException('Invalid application detail');
    }
    final item = matches.single;
    // A failed task read must not hide the application's documents or status.
    final progress = await request(
      () async => applicationProgress(
        apiBody(await remote.tasks(positiveId(id), session)),
        positiveId(id),
      ),
    );
    return _parse(
      item,
      selected.owner.name,
      stages: progress.getOrElse(() => const []),
      progressUnavailable: progress.isLeft(),
      documents: applicationDocuments(item),
    );
  });

  @override
  Future<Either<Failure, List<ApplicationFee>>> getFees(String applicationId) =>
      _forClientApplication(applicationId, (selected, session) async {
        final body = apiBody(await remote.payments(session));
        return applicationFees(body, positiveId(selected.id));
      });

  ApplicationRecord _parse(
    ApiRow data,
    String fallback, {
    List<ApplicationDocument> documents = const [],
    List<ApplicationStage> stages = const [],
    bool progressUnavailable = false,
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
    final owner = name.isEmpty ? fallback : name;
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
    final comment = plainText(data['comment']);
    return ApplicationRecord(
      id: id,
      reference: reference,
      documents: documents,
      stages: stages,
      progressUnavailable: progressUnavailable,
      title: title,
      arabicTitle: stringField(service['ar_name'], title),
      owner: ApplicationOwner(owner, owner, owner),
      submitted: DateTime.utc(created.year, created.month, created.day),
      type: [programme, en].where((s) => s.isNotEmpty).join(' · '),
      arabicType: [
        stringField(program['ar_country_name'], programme),
        ar,
      ].where((s) => s.isNotEmpty).join(' · '),
      note: comment,
      arabicNote: comment,
      status: switch (stringField(data['status']).toLowerCase()) {
        'pending' => ApplicationStatus.submitted,
        'approved' => ApplicationStatus.approved,
        'underreview' => ApplicationStatus.review,
        'inprogress' => ApplicationStatus.inProgress,
        'unapprove' => ApplicationStatus.rejected,
        'completed' => ApplicationStatus.completed,
        _ => ApplicationStatus.unknown,
      },
    );
  }
}
