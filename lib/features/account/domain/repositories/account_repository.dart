import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/account_overview.dart';
import '../entities/safety_box_pin.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';
import '../entities/personal_details.dart';
import '../entities/profile_photo_upload.dart';

abstract interface class AccountRepository {
  Future<Either<Failure, SafetyBoxPinStatus>> saveSafetyBoxPin(
    SafetyBoxPin pin,
  );
  Future<Either<Failure, PersonalDetails>> getPersonalDetails();
  Future<Either<Failure, PersonalDetails>> savePersonalDetails(
    PersonalDetails details, {
    ProfilePhotoUpload? photo,
  });
  Future<Either<Failure, AccountOverview>> getOverview({
    bool reuseRecent = false,
  });
  Future<Either<Failure, AccountOverview>> updatePreferences({
    bool? biometricSignIn,
    bool? notifications,
  });
}
