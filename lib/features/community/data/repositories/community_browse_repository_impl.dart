import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../domain/entities/community_overview.dart';
import '../../domain/repositories/community_browse_repository.dart';
import '../datasources/community_remote_datasource.dart';

@LazySingleton(as: CommunityBrowseRepository)
class CommunityBrowseRepositoryImpl extends BaseRepositoryImpl
    implements CommunityBrowseRepository {
  CommunityBrowseRepositoryImpl(this.remote, this.auth);
  final CommunityRemoteDataSource remote;
  final AuthBloc auth;
  static int _id(Object? value) {
    if (value is! int || value <= 0) {
      throw const FormatException('Invalid community ID');
    }
    return value;
  }

  @override
  Future<Either<Failure, CommunityOverview>> getOverview() async {
    if (auth.state != AuthStatus.authenticated) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.unauthenticated),
      );
    }
    final revision = auth.revision;
    final result = await request(() async {
      final response = await remote.browse();
      final data = response.data.data;
      if (response.response.statusCode != 200 ||
          response.data.error != null ||
          response.data.errorsMessage != null ||
          data is! Map ||
          data['joined_community_ids'] is! List ||
          data['communities'] is! List) {
        throw const FormatException('Invalid community overview');
      }
      final joined = (data['joined_community_ids'] as List).map(_id).toSet();
      final active = data['active_community_id'] == null
          ? null
          : _id(data['active_community_id']);
      final communities = <BrowsableCommunity>[];
      final ids = <int>{};
      for (final row in data['communities'] as List) {
        if (row is! Map) throw const FormatException('Invalid community');
        final id = _id(row['id']),
            name = row['en_name'],
            arabic = row['ar_name'],
            count = row['members_count'];
        if (!ids.add(id) ||
            name is! String ||
            name.trim().isEmpty ||
            (arabic != null && arabic is! String) ||
            count is! int ||
            count < 0) {
          throw const FormatException('Invalid community fields');
        }
        communities.add(
          BrowsableCommunity(
            id: id,
            name: name.trim(),
            slug: row['slug'] is String ? (row['slug'] as String).trim() : null,
            arabicName: arabic is String ? arabic.trim() : '',
            membersCount: count,
          ),
        );
      }
      final message = data['message'];
      if (message != null && message is! String) {
        throw const FormatException('Invalid community message');
      }
      return CommunityOverview(
        communities: List.unmodifiable(communities),
        joinedIds: joined,
        activeId: active,
        message: message as String?,
      );
    });
    if (auth.revision != revision) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
    }
    return result;
  }
}
