import 'package:dartz/dartz.dart';
import '../entities/failures.dart';

enum PortalFeature {
  calendar,
  support;

  static const calendarRoles = {
    'Owner',
    'Manager',
    'Admin',
    'Client',
    'Accounts',
  };
  static const supportRoles = {
    ...calendarRoles,
    'CorporateOwner',
    'CorporateManager',
    'CorporateAdmin',
    'CorporateAccounts',
    'PartnerOwner',
    'PartnerManager',
    'PartnerAdmin',
    'PartnerAccounts',
  };

  bool allows(Set<String> roles) =>
      roles.any((this == calendar ? calendarRoles : supportRoles).contains);
}

/// The calendar can request the client-only feed using the same verified profile.
class PortalGrant {
  const PortalGrant({this.clientId});
  final int? clientId;
}

abstract interface class PortalAccessRepository {
  Future<Either<Failure, PortalGrant>> check(
    PortalFeature feature, {
    bool reuseGuardCheck = false,
  });
}
