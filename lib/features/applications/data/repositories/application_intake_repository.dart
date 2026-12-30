import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../account/data/models/profile_model.dart';
import '../../../services/domain/entities/service_detail.dart';
import '../../domain/entities/application_intake.dart';
import '../models/family_member_draft.dart';
import 'application_files.dart';

/// One instance per form, scoped to the Client who opened it.
@injectable
class ApplicationIntakeRepository extends BaseRepositoryImpl {
  ApplicationIntakeRepository(this.dio, this.auth) : revision = auth.revision;
  final Dio dio;
  final AuthBloc auth;
  final int revision;
  IntakeOptions? _options;
  int? _destination;
  List<FormQuestion>? _questions;
  bool _inFlight = false, _sent = false;
  bool get current =>
      auth.state == AuthStatus.authenticated && auth.revision == revision;
  static const _cancelled = ServerFailure(errorCode: ServerErrorCode.cancelled);
  Options _session() => Options(
    followRedirects: false,
    extra: {
      AuthInterceptor.requiresAuth: true,
      AuthInterceptor.expectedRevision: revision,
    },
  );

  Future<Object?> _read(String path, {bool private = false}) async {
    if (!current) throw const FormatException();
    final response = await dio.get<dynamic>(
      path,
      options: private
          ? _session()
          : Options(
              followRedirects: false,
              extra: {AuthInterceptor.skipAuth: true},
            ),
    );
    if (!current || response.statusCode != 200) throw const FormatException();
    return response.data;
  }

  Future<Applicant> _profile() async {
    final data = row(row(await _read('profile', private: true))['data']);
    final profile = ProfileModel(data, Uri.parse(dio.options.baseUrl));
    if (!profile.roles.contains('Client')) {
      throw const FormatException('Client required');
    }
    return Applicant(
      profile.userId,
      profile.firstName,
      profile.lastName,
      profile.email,
      profile.areaCode,
      profile.mobile,
      profile.birthDate,
    );
  }

  int _fileLimit = ApplicationFile.limit;
  int get fileLimit => _fileLimit;
  String get fileLimitMb => (_fileLimit / (1024 * 1024)).toStringAsFixed(
    _fileLimit % (1024 * 1024) == 0 ? 0 : 2,
  );

  Future<int> _uploadLimit() async {
    try {
      final limits = row(await _read('service-form/upload-limits'));
      final bytes = positiveId(limits['max_upload_size_bytes']);
      return bytes > attachmentLimit ? attachmentLimit : bytes;
    } on Exception {
      return ApplicationFile.limit;
    }
  }

  Future<Either<Failure, IntakeOptions>> load(PublicService service) =>
      request(() async {
        final applicant = await _profile();
        final data = row(await _read('services/${service.slug}'));
        if (data['slug'] != null && data['slug'] != service.slug) {
          throw const FormatException();
        }
        final id = positiveId(data['id']);
        final limit = service == PublicService.attestation
            ? _uploadLimit()
            : null;
        final countries = rows(await _read('program-calculator/nationality'));
        if (limit != null) _fileLimit = await limit;
        if (!current) throw const FormatException();
        final names = <String, String>{};
        for (final c in countries) {
          final name = stringField(c['name']),
              nationality = stringField(c['nationality']);
          if (name.isNotEmpty && nationality.isNotEmpty) {
            names[name] = nationality;
          }
        }
        final destinations = <int, String>{};
        if (service == PublicService.visaApplication) {
          final flags = rows(row(await _read('get-flag/$id'))['getFlags']);
          for (final country in flags) {
            if (positiveId(country['service_id']) != id ||
                country['deleted_at'] != null) {
              continue;
            }
            destinations[positiveId(country['id'])] = requiredText(
              country['country_name'],
            );
          }
          if (destinations.isEmpty) {
            throw const FormatException('Missing programmes');
          }
        }
        if (names.isEmpty) throw const FormatException();
        _destination = null;
        _questions = null;
        return _options = IntakeOptions(
          service,
          id,
          applicant,
          Map.unmodifiable(names),
          Map.unmodifiable(destinations),
        );
      });

  Future<Either<Failure, List<FormQuestion>>> questions(int destination) =>
      request(() async {
        final options = _options;
        if (options == null || !options.destinations.containsKey(destination)) {
          throw const FormatException();
        }
        _questions = null;
        _destination = destination;
        final data = row(
          await _read('get-flag-data/${options.service.slug}/$destination'),
        );
        final flag = row(data['flag']);
        if (_destination != destination ||
            positiveId(flag['service_id']) != options.serviceId ||
            positiveId(flag['id']) != destination) {
          throw const FormatException('Destination changed');
        }
        final form = data['questionnaire'];
        final result = <FormQuestion>[];
        if (form != null) {
          final fields = row(form);
          if (flag['form1_id'] != null &&
              positiveId(fields['id']) != positiveId(flag['form1_id'])) {
            throw const FormatException();
          }
          final indexes = <int>{};
          for (final key in fields.keys) {
            final match = RegExp(r'^(?:en|ar)_qust([1-9]\d*)$').firstMatch(key);
            if (match != null) indexes.add(positiveId(match[1]));
          }
          for (final index in indexes.toList()..sort()) {
            final en = plainText(fields['en_qust$index']),
                ar = plainText(fields['ar_qust$index']);
            if (en.isNotEmpty || ar.isNotEmpty) {
              result.add(
                FormQuestion(index, en.isEmpty ? ar : en, ar.isEmpty ? en : ar),
              );
            }
          }
        } else if (flag['form1_id'] != null) {
          throw const FormatException();
        }
        return _questions = List.unmodifiable(result);
      });

  /// Non-biometric forms have no idempotency key. Only an explicit 422
  /// validation response allows a repeat submission from this form.
  bool get checkBeforeRetry => _sent;
  static const attachmentLimit = ApplicationFile.maxIntakeBytes;

  // A null family means individual intake. A selected but empty family
  // cannot silently become an individual application.
  Future<Either<Failure, String>> submit(
    ApplicationDraft draft,
    List<ApplicationFile> files, {
    List<FamilyMemberDraft>? family,
  }) async {
    if (!current || _sent || _inFlight) return const Left(_cancelled);
    _inFlight = true;
    try {
      final outcome = await request(() async {
        final options = draft.options;
        final applicant = options.applicant;
        if (!identical(options, _options) ||
            !applicant.hasContact ||
            draft.first.trim().isEmpty ||
            draft.last.trim().isEmpty ||
            !options.nationalities.containsValue(draft.nationality) ||
            !options.nationalities.containsKey(draft.residence)) {
          throw const FormatException();
        }
        final visa = options.service == PublicService.visaApplication;
        final today = DateTime.now();
        final members = family ?? const <FamilyMemberDraft>[];
        if ((family != null && members.isEmpty) ||
            members.any((m) => !m.validFor(visa: visa, today: today)) ||
            (!visa && (draft.package == 'FamilyPackage') != (family != null))) {
          throw const FormatException('Invalid family application');
        }
        final total =
            files.fold<int>(0, (n, f) => n + f.bytes.length) +
            members.fold<int>(0, (n, m) => n + m.bytes);
        if (total > attachmentLimit ||
            members
                .expand((member) => member.files)
                .any((file) => !file.validFor(_fileLimit))) {
          throw const FormatException('Attachment limit');
        }
        final values = <String, String>{
          'service_id': options.serviceId.toString(),
          'app_type': family == null ? 'indiv' : 'family',
          if (family != null) ...{
            'numFamilyMembers': members.length.toString(),
            if (visa) 'documentType': 'family',
          },
          'firstName': draft.first.trim(),
          'lastName': draft.last.trim(),
          'email': applicant.email,
          'countryCode': applicant.dial,
          'mobile': applicant.mobile,
          'nationality': draft.nationality,
          'residentCountry': draft.residence.toUpperCase(),
        };
        if (visa) {
          final birth = draft.birth;
          if (birth == null ||
              !adultOn(birth, today) ||
              draft.transferLink.isNotEmpty ||
              files.isNotEmpty ||
              _destination != draft.destination ||
              _questions == null ||
              !options.destinations.containsKey(draft.destination)) {
            throw const FormatException();
          }
          values['DOB'] = birth.toIso8601String().split('T').first;
          values['applying_country'] = draft.destination.toString();
          for (final question in _questions!) {
            values['answer${question.index}'] = requiredText(
              draft.answers[question.index],
            );
          }
        } else {
          if (!ApplicationDraft.types.contains(draft.attestationType) ||
              (family == null &&
                  !ApplicationDraft.packages.contains(draft.package)) ||
              (files.isEmpty
                  ? !FamilyMemberDraft.validLink(draft.transferLink)
                  : draft.transferLink.isNotEmpty) ||
              files.any((f) => !f.validFor(_fileLimit))) {
            throw const FormatException();
          }
          if (draft.transferLink.isNotEmpty) {
            values['wetransfer'] = draft.transferLink;
          }
          values['documentAttestationType'] = draft.attestationType!;
          values['documentAttestationPackage'] = draft.package!;
        }
        for (final (index, member) in members.indexed) {
          final prefix = 'familyMember$index';
          values['${prefix}relationship'] = member.relationship.name;
          values['${prefix}gender'] = member.gender?.name ?? '';
          if (visa) {
            values['${prefix}firstName'] = member.first.trim();
            values['${prefix}lastName'] = member.last.trim();
            values['${prefix}DOB'] = member.birth!
                .toIso8601String()
                .split('T')
                .first;
          } else if (member.link.isNotEmpty) {
            values['${prefix}wetransfer'] = member.link;
          }
        }
        final body = FormData.fromMap(values);
        void attach(String prefix, List<ApplicationFile> attachments) {
          for (final (index, file) in attachments.indexed) {
            body.files.add(
              MapEntry(
                '${prefix}files$index',
                file.multipart(maxBytes: _fileLimit),
              ),
            );
          }
        }

        attach('', files);
        for (final (index, member) in members.indexed) {
          attach('familyMember$index', member.files);
        }
        final latest = await _profile();
        if (latest.userId != applicant.userId ||
            latest.email != applicant.email ||
            latest.mobile != applicant.mobile ||
            latest.dial != applicant.dial) {
          throw const FormatException('Profile changed');
        }
        if (!current) throw const FormatException();
        _sent = true;
        final response = await dio.post<dynamic>(
          'service-form',
          data: body,
          options: _session(),
        );
        final data = row(response.data);
        if (response.statusCode != 200 ||
            data['success'] != true ||
            data['errors'] != null ||
            data['error'] != null) {
          throw const FormatException();
        }
        final code = data['app_main_id'];
        return code is int ? positiveId(code).toString() : requiredText(code);
      });
      if (!current) return const Left(_cancelled);
      outcome.fold((f) {
        if (f case ServerFailure(statusCode: 422)) _sent = false;
      }, (_) {});
      return outcome;
    } finally {
      _inFlight = false;
    }
  }
}
