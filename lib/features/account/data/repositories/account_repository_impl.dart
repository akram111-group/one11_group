import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../notifications/data/notification_preference.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';
import '../../domain/entities/account_overview.dart';
import '../../domain/entities/personal_details.dart';
import '../../domain/entities/profile_photo_upload.dart';
import '../../domain/entities/safety_box_pin.dart';
import '../../domain/repositories/account_repository.dart';
import '../datasources/profile_remote_datasource.dart';
import '../models/profile_model.dart';

@LazySingleton(as: AccountRepository)
class AccountRepositoryImpl extends BaseRepositoryImpl
    implements AccountRepository {
  AccountRepositoryImpl(this.remote, this.configuration, this.auth, this.prefs);
  final SharedPreferences prefs;
  final ProfileRemoteDataSource remote;
  final Configuration configuration;
  final AuthBloc auth;
  Future<Either<Failure, T>> _scoped<T>(
    Future<T> Function(int revision) body,
  ) async {
    final revision = auth.revision;
    final result = await request(() => body(revision));
    if (auth.revision != revision) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
    }
    return result.leftMap((failure) {
      if (failure is ServerFailure && failure.statusCode == 400) {
        final message = failure.message;
        final field = message?.toLowerCase().contains('email') == true
            ? 'email'
            : message?.toLowerCase().contains('mobile') == true
            ? 'mobile'
            : null;
        if (message != null && field != null) {
          return ServerFailure(
            errorCode: failure.errorCode,
            statusCode: failure.statusCode,
            message: message,
            fieldErrors: {
              field: [message],
            },
          );
        }
      }
      return failure;
    });
  }

  // The account tab, notification preferences and push restoration may open
  // together. Share only a read already in progress for this exact session.
  ({int revision, Future<ProfileModel> response})? _pendingProfile;

  // Only form prefills opt in. Authorization checks always use the default
  // fresh read. Never persist a profile or reuse it across auth revisions.
  ({int revision, Stopwatch age, AccountOverview value})? _recentOverview;

  Future<ProfileModel> _readProfile(int revision, {bool fresh = false}) {
    final pending = _pendingProfile;
    if (!fresh && pending != null && pending.revision == revision) {
      return pending.response;
    }
    late final Future<ProfileModel> response;
    _recentOverview = null;
    response = _fetch()
        .then((profile) {
          if (auth.revision == revision &&
              identical(_pendingProfile?.response, response)) {
            _recentOverview = (
              revision: revision,
              age: Stopwatch()..start(),
              value: profile.overview,
            );
          }
          return profile;
        })
        .whenComplete(() {
          if (identical(_pendingProfile?.response, response)) {
            _pendingProfile = null;
          }
        });
    _pendingProfile = (revision: revision, response: response);
    return response;
  }

  Future<ProfileModel> _fetch() async {
    try {
      final response = await remote.getProfile();
      final body = response.data;
      if (response.response.statusCode != 200 ||
          body.data is! Map<String, dynamic> ||
          body.error != null ||
          body.errorsMessage != null) {
        throw const FormatException('Invalid profile response');
      }
      return ProfileModel(
        body.data as Map<String, dynamic>,
        Uri.parse(configuration.baseUrl),
      );
    } on TypeError {
      throw const FormatException('Invalid profile response');
    }
  }

  @override
  Future<Either<Failure, AccountOverview>> getOverview({
    bool reuseRecent = false,
  }) => _scoped((revision) async {
    final recent = _recentOverview;
    final profile =
        reuseRecent &&
            recent != null &&
            recent.revision == revision &&
            recent.age.elapsed < const Duration(seconds: 30)
        ? recent.value
        : (await _readProfile(revision)).overview;
    return profile.withPreferences(
      notifications: prefs.notificationsWanted(profile.userId!),
    );
  });
  @override
  Future<Either<Failure, PersonalDetails>> getPersonalDetails() =>
      _scoped((revision) async => (await _readProfile(revision)).details);
  @override
  Future<Either<Failure, PersonalDetails>> savePersonalDetails(
    PersonalDetails details, {
    ProfilePhotoUpload? photo,
  }) => _scoped((revision) async {
    final date = details.dateOfBirth;
    if (date == null) throw const FormatException('Birthday required');
    final form = FormData.fromMap({
      'name': details.firstName.trim(),
      'lastName': details.lastName.trim(),
      'email': details.email.trim(),
      'areaCode': details.country.callingCode.substring(1),
      'mobile': details.nationalNumber,
      'dob':
          '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}',
    });
    if (photo != null) {
      form.files.add(
        MapEntry(
          'profileImage',
          MultipartFile.fromBytes(photo.bytes, filename: photo.name),
        ),
      );
    }
    try {
      final response = await remote.updateProfile(form);
      if (response.response.statusCode != 200 ||
          response.data.data != null ||
          response.data.message?.trim().isNotEmpty != true ||
          response.data.error != null ||
          response.data.errorsMessage != null) {
        throw const FormatException('Invalid update response');
      }
    } on TypeError {
      throw const FormatException('Invalid update response');
    }
    if (auth.revision != revision) {
      throw const FormatException('Session changed');
    }
    // Server may retain UAE PASS-linked email or canonicalize the photo URL.
    return (await _readProfile(revision, fresh: true)).details;
  });
  @override
  Future<Either<Failure, AccountOverview>> updatePreferences({
    bool? biometricSignIn,
    bool? notifications,
  }) async {
    if (notifications == null || biometricSignIn != null) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.serviceUnavailable),
      );
    }
    // Builds without a push host can still remember the account's preference.
    return _scoped((revision) async {
      final profile = await _readProfile(revision);
      if (auth.revision != revision ||
          !await prefs.saveNotificationsWanted(profile.userId, notifications)) {
        throw const FormatException('Could not save notification preference');
      }
      return profile.overview.withPreferences(notifications: notifications);
    });
  }

  @override
  Future<Either<Failure, SafetyBoxPinStatus>> saveSafetyBoxPin(
    SafetyBoxPin pin,
  ) => _scoped((revision) async {
    final current = await _fetch();
    if (auth.revision != revision ||
        current.pinStatus != SafetyBoxPinStatus.notSet) {
      throw const FormatException('New PIN creation requires an unset PIN');
    }
    final response = await remote.createPin({'pin': pin.value});
    if (response.response.statusCode != 200 ||
        response.data.message?.trim().isNotEmpty != true ||
        response.data.data != null ||
        response.data.error != null ||
        response.data.errorsMessage != null) {
      throw const FormatException('Invalid PIN creation response');
    }
    if (auth.revision != revision) {
      throw const FormatException('Session changed');
    }
    final status = (await _readProfile(revision, fresh: true)).pinStatus;
    if (status != SafetyBoxPinStatus.configured) {
      throw const FormatException('PIN creation not confirmed');
    }
    return status!;
  });
}
