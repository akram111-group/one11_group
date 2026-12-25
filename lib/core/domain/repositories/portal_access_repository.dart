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

abstract interface class PortalAccessRepository {
  Future<Either<Failure, Unit>> check(
    PortalFeature feature, {
    bool reuseGuardCheck = false,
  });
}
