import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/account_overview.dart';
import '../../domain/entities/safety_box_pin.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';
import '../../domain/entities/personal_details.dart';
import '../../domain/entities/profile_photo_upload.dart';
import '../../domain/repositories/account_repository.dart';

/// Unavailable repository retained for explicit tests/previews; not injected.
/// Never invent profile details, verification, PIN state or biometric enrollment.
class PendingAccountRepository implements AccountRepository {
  @override
  Future<Either<Failure, SafetyBoxPinStatus>> saveSafetyBoxPin(
    SafetyBoxPin pin,
  ) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
  @override
  Future<Either<Failure, PersonalDetails>> getPersonalDetails() async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
  @override
  Future<Either<Failure, PersonalDetails>> savePersonalDetails(
    PersonalDetails details, {
    ProfilePhotoUpload? photo,
  }) async =>
      const Left(ServerFailure(errorCode: ServerErrorCode.serviceUnavailable));
  static const _unavailable = Left<Failure, AccountOverview>(
    ServerFailure(errorCode: ServerErrorCode.serviceUnavailable),
  );
  @override
  Future<Either<Failure, AccountOverview>> getOverview({
    bool reuseRecent = false,
  }) async => _unavailable;
  @override
  Future<Either<Failure, AccountOverview>> updatePreferences({
    bool? biometricSignIn,
    bool? notifications,
  }) async => _unavailable;
}
