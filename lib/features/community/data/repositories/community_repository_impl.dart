import '../../../../core/utils/files/profile_image_url.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/models/base_response.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/configuration.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../account/data/datasources/profile_remote_datasource.dart';
import '../../../account/domain/entities/profile_photo_upload.dart';
import '../../domain/entities/community_setup.dart';
import '../../domain/repositories/community_repository.dart';
import '../datasources/community_remote_datasource.dart';

@Injectable(as: CommunityRepository)
class CommunityRepositoryImpl extends BaseRepositoryImpl
    implements CommunityRepository {
  CommunityRepositoryImpl(
    this.remote,
    this.profile,
    this.configuration,
    this.auth,
  );
  final CommunityRemoteDataSource remote;
  final ProfileRemoteDataSource profile;
  final Configuration configuration;
  final AuthBloc auth;
  Set<String> _nationalities = {};
  final Map<String, List<CommunityChoice>> _choices = {};
  int? _setupRevision, _profileId;
  static String _text(Object? value) => value == null
      ? ''
      : value is String
      ? value
      : throw const FormatException('Invalid community text');
  dynamic _data(HttpResponse<BaseResponse<dynamic>> response) {
    if (response.response.statusCode != 200 ||
        response.data.error != null ||
        response.data.errorsMessage != null) {
      throw const FormatException('Invalid community response');
    }
    return response.data.data;
  }

  Future<Either<Failure, T>> _scoped<T>(
    Future<T> Function(int revision) body,
  ) async {
    final revision = auth.revision;
    final result = await request(() async {
      try {
        return await body(revision);
      } on TypeError {
        throw const FormatException('Invalid community response');
      }
    });
    return revision == auth.revision
        ? result
        : const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
  }

  Future<Map<String, dynamic>> _profile() async {
    final value = _data(await profile.getProfile());
    if (value is! Map<String, dynamic> ||
        value['id'] is! int ||
        (value['id'] as int) <= 0) {
      throw const FormatException('Invalid profile');
    }
    return value;
  }

  List<CommunityChoice> _nationalityChoices(Object? body) {
    if (body is! List) throw const FormatException('Invalid nationalities');
    return List.unmodifiable(
      body.map((value) {
        if (value is! Map ||
            value['value'] is! String ||
            (value['value'] as String).trim().isEmpty ||
            value['label'] is! String) {
          throw const FormatException('Invalid nationality option');
        }
        return CommunityChoice(
          id: value['value'] as String,
          name: value['label'] as String,
        );
      }),
    );
  }

  Future<List<CommunityChoice>> _communities(
    String nationality,
    int revision,
  ) async {
    if (nationality.trim().isEmpty || nationality.length > 150) {
      throw const FormatException('Nationality required');
    }
    final value = _data(await remote.communities(nationality));
    if (value is! List) throw const FormatException('Invalid communities');
    final choices = List<CommunityChoice>.unmodifiable(
      value.map((entry) {
        if (entry is! Map) throw const FormatException('Invalid community');
        final id = entry['id'];
        final String key;
        if (id is int && id > 0) {
          key = '$id';
        } else if (id == null && entry['value'] == '__default__') {
          key = '__default__';
        } else {
          throw const FormatException('Invalid community ID');
        }
        final name = _text(entry['en_name']);
        if (name.isEmpty) {
          throw const FormatException('Community name required');
        }
        return CommunityChoice(
          id: key,
          name: name,
          arabicName: entry['ar_name'] as String?,
        );
      }),
    );
    if (auth.revision == revision) _choices[nationality] = choices;
    return choices;
  }

  Uri? _avatar(Map<String, dynamic> user) =>
      profileImageUrl(user['profileImage'], Uri.parse(configuration.baseUrl)) ??
      profileImageUrl(user['image'], Uri.parse(configuration.baseUrl));

  @override
  Future<Either<Failure, CommunitySetup>> getSetup() => _scoped((
    revision,
  ) async {
    final responses = await Future.wait([
      _profile(),
      remote.nationalities().then(_data),
    ]);
    if (auth.revision != revision) {
      throw const FormatException('Session changed');
    }
    final user = responses[0] as Map<String, dynamic>;
    final nations = _nationalityChoices(responses[1]);
    final savedNationality = _text(user['nationality']);
    final nationality = nations
        .where(
          (choice) =>
              choice.id.toLowerCase() == savedNationality.trim().toLowerCase(),
        )
        .firstOrNull
        ?.id;
    final choices = nationality == null
        ? <CommunityChoice>[]
        : await _communities(nationality, revision);
    if (auth.revision != revision) {
      throw const FormatException('Session changed');
    }
    _nationalities = nations.map((choice) => choice.id).toSet();
    _setupRevision = revision;
    _profileId = user['id'] as int;
    final savedCommunity = user['social_community_id']?.toString();
    final code = _text(user['areaCode']).replaceFirst(RegExp(r'^\+'), '');
    final mobile = _text(user['mobile']).trim();
    return CommunitySetup(
      name: [
        _text(user['name']),
        _text(user['lastName']),
      ].where((part) => part.isNotEmpty).join(' '),
      mobile: mobile.isEmpty || code.isEmpty || mobile.startsWith('+')
          ? mobile
          : '+$code $mobile',
      avatar: _avatar(user),
      nationalities: nations,
      communities: choices,
      nationalityId: nationality,
      communityId: choices.any((choice) => choice.id == savedCommunity)
          ? savedCommunity
          : choices.firstOrNull?.id,
      occupation: _text(user['job_title']),
    );
  });
  @override
  Future<Either<Failure, List<CommunityChoice>>> getCommunities(
    String nationality,
  ) => _scoped((revision) async {
    if (_setupRevision != revision || !_nationalities.contains(nationality)) {
      throw const FormatException('Invalid nationality selection');
    }
    return _communities(nationality, revision);
  });
  @override
  Future<Either<Failure, Unit>> join(
    CommunityMembershipInput input, {
    ProfilePhotoUpload? photo,
  }) => _scoped((revision) async {
    if (_setupRevision != revision ||
        !_nationalities.contains(input.nationalityId) ||
        !(_choices[input.nationalityId]?.any(
              (choice) => choice.id == input.communityId,
            ) ??
            false) ||
        (input.occupation?.trim().length ?? 0) > 150) {
      throw const FormatException('Invalid community membership');
    }
    final id = input.communityId == '__default__'
        ? null
        : int.tryParse(input.communityId);
    if (input.communityId != '__default__' && (id == null || id <= 0)) {
      throw const FormatException('Invalid community ID');
    }
    final fields = FormData.fromMap({
      'nationality': input.nationalityId,
      // The pinned form/injection generators cannot parse null-aware entries.
      // ignore: use_null_aware_elements
      if (id != null) 'social_community_id': id,
      'job_title': input.occupation?.trim() ?? '',
    });
    if (photo != null) {
      fields.files.add(
        MapEntry(
          'profileImage',
          MultipartFile.fromBytes(photo.bytes, filename: photo.name),
        ),
      );
    }
    final response = await remote.join(fields);
    final user = _data(response);
    if (response.data.message?.trim().isNotEmpty != true ||
        user is! Map ||
        user['id'] is! int ||
        user['id'] != _profileId ||
        (id != null && user['social_community_id'] != id) ||
        user['social_community_id'] is! int ||
        (user['social_community_id'] as int) <= 0) {
      throw const FormatException('Invalid join response');
    }
    if (auth.revision != revision) {
      throw const FormatException('Session changed');
    }
    // A failed profile refresh must not invite a second, already committed join.
    await request(_profile);
    return unit;
  });
}
