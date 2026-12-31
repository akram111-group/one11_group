import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../domain/entities/failures.dart';
import '../../domain/repositories/portal_access_repository.dart';
import '../../presentation/blocs/auth/auth_bloc.dart';
import '../../../features/account/domain/repositories/account_repository.dart';

@LazySingleton(as: PortalAccessRepository)
class PortalAccessRepositoryImpl implements PortalAccessRepository {
  PortalAccessRepositoryImpl(this.auth, this.account);
  final AuthBloc auth;
  final AccountRepository account;
  ({int revision, PortalGrant grant})? _calendarGrant;
  @override
  Future<Either<Failure, PortalGrant>> check(
    PortalFeature feature, {
    bool reuseGuardCheck = false,
  }) async {
    try {
      if (auth.state == AuthStatus.unknown) await auth.restore();
      if (auth.state != AuthStatus.authenticated) {
        return const Left(
          ServerFailure(errorCode: ServerErrorCode.unauthenticated),
        );
      }
      final revision = auth.revision;
      // A mounted tab can reload after sign-in without entering the route guard.
      // Consume a matching guard check once, otherwise verify the new profile.
      if (feature == PortalFeature.calendar) {
        final cached = _calendarGrant;
        _calendarGrant = null;
        if (reuseGuardCheck && cached != null && cached.revision == revision) {
          return Right(cached.grant);
        }
      }
      final profile = await account.getOverview();
      if (revision != auth.revision || auth.state != AuthStatus.authenticated) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      return profile.flatMap((value) {
        if (!feature.allows(value.roles)) {
          return const Left(
            ServerFailure(errorCode: ServerErrorCode.forbidden),
          );
        }
        final clientOnly =
            feature == PortalFeature.calendar &&
            value.roles.contains('Client') &&
            !value.roles.any(
              (role) =>
                  role != 'Client' &&
                  PortalFeature.calendarRoles.contains(role),
            );
        final grant = PortalGrant(clientId: clientOnly ? value.userId : null);
        if (feature == PortalFeature.calendar && !reuseGuardCheck) {
          _calendarGrant = (revision: revision, grant: grant);
        }
        return Right(grant);
      });
    } on Exception {
      return const Left(CacheFailure());
    }
  }
}
