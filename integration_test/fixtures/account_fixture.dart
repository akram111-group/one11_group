import 'package:dartz/dartz.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/core/utils/assets_generated/assets.gen.dart';
import 'package:one11_group/features/account/domain/entities/account_overview.dart';
import 'package:one11_group/features/account/domain/entities/safety_box_pin.dart';
import 'package:one11_group/features/account/domain/entities/personal_details.dart';
import 'package:one11_group/features/account/domain/entities/profile_photo_upload.dart';
import 'package:one11_group/features/auth/domain/entities/dialing_country.dart';
import 'package:one11_group/features/account/domain/repositories/account_repository.dart';
import 'package:one11_group/features/safety_box/domain/entities/safety_box_pin_status.dart';
import 'package:one11_group/injection.dart';

/// Figma sample identity and settings, used only by explicit tests/previews.
class AccountDesignFixture implements AccountRepository {
  AccountDesignFixture({
    SafetyBoxPinStatus pinStatus = SafetyBoxPinStatus.configured,
  }) : overview = AccountOverview(
         userId: 101,
         roles: {'Client'},
         name: 'Angel Test',
         firstName: 'Angel',
         mobile: '+971501234567',
         email: 'angel@example.com',
         avatar: Uri(
           scheme: 'asset',
           path: Assets.icons.png.account.avatar.path,
         ),
         verifiedWithUaePass: true,
         overduePayments: 1,
         passwordChangedMonthsAgo: 3,
         pinStatus: pinStatus,
         biometricSignInEnabled: true,
         notificationsEnabled: true,
         hasUnreadNotifications: true,
       );
  late PersonalDetails personalDetails = PersonalDetails(
    firstName: 'Angel',
    lastName: 'Test',
    dateOfBirth: DateTime(1980, 10, 27),
    email: 'angel@example.com',
    country: DialingCountry.uae,
    nationalNumber: '501234567',
    avatar: overview.avatar,
  );
  Failure? detailsFailure, saveDetailsFailure;
  int detailsLoads = 0, detailsSaves = 0;
  PersonalDetails? lastSaved;
  ProfilePhotoUpload? lastPhoto;
  @override
  Future<Either<Failure, PersonalDetails>> getPersonalDetails() async {
    detailsLoads++;
    final error = detailsFailure;
    return error == null ? Right(personalDetails) : Left(error);
  }

  @override
  Future<Either<Failure, PersonalDetails>> savePersonalDetails(
    PersonalDetails details, {
    ProfilePhotoUpload? photo,
  }) async {
    detailsSaves++;
    lastSaved = details;
    lastPhoto = photo;
    final error = saveDetailsFailure;
    if (error != null) return Left(error);
    final avatar = photo == null
        ? details.avatar
        : Uri.dataFromBytes(
            photo.bytes,
            mimeType: photo.name.endsWith('.png') ? 'image/png' : 'image/jpeg',
          );
    personalDetails = PersonalDetails(
      firstName: details.firstName,
      lastName: details.lastName,
      dateOfBirth: details.dateOfBirth,
      email: details.email,
      country: details.country,
      nationalNumber: details.nationalNumber,
      avatar: avatar,
    );
    overview = AccountOverview(
      userId: overview.userId,
      roles: overview.roles,
      name: '${details.firstName} ${details.lastName}',
      firstName: details.firstName,
      mobile: '${details.country.callingCode}${details.nationalNumber}',
      email: details.email,
      avatar: avatar,
      verifiedWithUaePass: overview.verifiedWithUaePass,
      overduePayments: overview.overduePayments,
      passwordChangedMonthsAgo: overview.passwordChangedMonthsAgo,
      pinStatus: overview.pinStatus,
      biometricSignInEnabled: overview.biometricSignInEnabled,
      notificationsEnabled: overview.notificationsEnabled,
      hasUnreadNotifications: overview.hasUnreadNotifications,
    );
    return Right(personalDetails);
  }

  Failure? pinFailure;
  int pinSaves = 0;
  @override
  Future<Either<Failure, SafetyBoxPinStatus>> saveSafetyBoxPin(
    SafetyBoxPin pin,
  ) async {
    pinSaves++;
    if (pinFailure != null) return Left(pinFailure!);
    overview = AccountOverview(
      userId: overview.userId,
      roles: overview.roles,
      name: overview.name,
      firstName: overview.firstName,
      mobile: overview.mobile,
      email: overview.email,
      avatar: overview.avatar,
      verifiedWithUaePass: overview.verifiedWithUaePass,
      overduePayments: overview.overduePayments,
      passwordChangedMonthsAgo: overview.passwordChangedMonthsAgo,
      pinStatus: SafetyBoxPinStatus.configured,
      biometricSignInEnabled: overview.biometricSignInEnabled,
      notificationsEnabled: overview.notificationsEnabled,
      hasUnreadNotifications: overview.hasUnreadNotifications,
    );
    return const Right(SafetyBoxPinStatus.configured);
  }

  AccountOverview overview;
  Failure? loadFailure, updateFailure;
  int loads = 0, saves = 0;

  static Future<AccountDesignFixture> install({
    SafetyBoxPinStatus pinStatus = SafetyBoxPinStatus.configured,
  }) async {
    await getIt.unregister<AccountRepository>();
    final fixture = AccountDesignFixture(pinStatus: pinStatus);
    getIt.registerSingleton<AccountRepository>(fixture);
    return fixture;
  }

  @override
  Future<Either<Failure, AccountOverview>> getOverview({
    bool reuseRecent = false,
  }) async {
    loads++;
    final error = loadFailure;
    return error == null ? Right(overview) : Left(error);
  }

  @override
  Future<Either<Failure, AccountOverview>> updatePreferences({
    bool? biometricSignIn,
    bool? notifications,
  }) async {
    saves++;
    final error = updateFailure;
    if (error != null) return Left(error);
    overview = overview.withPreferences(
      biometricSignIn: biometricSignIn,
      notifications: notifications,
    );
    return Right(overview);
  }
}
