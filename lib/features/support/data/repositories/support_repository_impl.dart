import 'dart:typed_data';
import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import 'package:dio/dio.dart';
import '../../../../core/data/utils/api_fields.dart';
import '../../../../core/data/utils/file_download.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/domain/repositories/portal_access_repository.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../account/domain/entities/account_overview.dart';
import '../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../../core/utils/files/file_utils.dart';
import '../../../account/domain/repositories/account_repository.dart';
import '../../domain/entities/support_ticket.dart';
import '../../domain/repositories/support_repository.dart';
import '../datasources/support_remote_datasource.dart';
import '../models/support_ticket_model.dart';

@LazySingleton(as: SupportRepository)
class SupportRepositoryImpl extends BaseRepositoryImpl
    implements SupportRepository {
  SupportRepositoryImpl(this.remote, this.auth, this.account);
  final SupportRemoteDataSource remote;
  final AuthBloc auth;
  final AccountRepository account;
  @override
  bool get supportsAttachments => true;

  Future<Either<Failure, T>> _scoped<T>(
    Future<Either<Failure, T>> Function(AccountOverview, Map<String, dynamic>)
    body,
  ) async {
    if (auth.state != AuthStatus.authenticated) {
      return const Left(
        ServerFailure(errorCode: ServerErrorCode.unauthenticated),
      );
    }
    final revision = auth.revision;
    Either<Failure, T> result;
    try {
      // A mounted screen or detail sheet may outlive the original route grant.
      final owner = await account.getOverview();
      if (auth.revision != revision || auth.state != AuthStatus.authenticated) {
        return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
      }
      result = await owner.fold<Future<Either<Failure, T>>>(
        (failure) async => Left(failure),
        (profile) async {
          if (!PortalFeature.support.allows(profile.roles) ||
              profile.userId == null) {
            return const Left(
              ServerFailure(errorCode: ServerErrorCode.forbidden),
            );
          }
          return body(profile, {AuthInterceptor.expectedRevision: revision});
        },
      );
    } on TypeError {
      result = const Left(
        ServerFailure(errorCode: ServerErrorCode.invalidData),
      );
    }
    if (revision != auth.revision) {
      final expired = result.fold(
        (f) => f is ServerFailure && f.statusCode == 401,
        (_) => false,
      );
      if (expired && auth.state == AuthStatus.unauthenticated) return result;
      return const Left(ServerFailure(errorCode: ServerErrorCode.cancelled));
    }
    return result.leftMap(
      (f) => f is ServerFailure && (f.statusCode ?? 0) >= 500
          ? ServerFailure(errorCode: f.errorCode, statusCode: f.statusCode)
          : f,
    );
  }

  ApiRow _body(HttpResponse<dynamic> response, {bool creation = false}) {
    final body = row(response.data);
    if (response.response.statusCode != (creation ? 201 : 200) ||
        body['errors'] != null ||
        body['error'] != null ||
        body['success'] == false) {
      throw const FormatException('Invalid ticket response');
    }
    return body;
  }

  @override
  Future<Either<Failure, SupportTicketPage>> getTickets({int page = 1}) =>
      _scoped(
        (profile, session) => request(() async {
          if (page < 1) throw const FormatException('Invalid page');
          return SupportTicketModel.page(
            _body(await remote.tickets(page, 20, session)),
            owner: profile.userId!,
            requested: page,
          );
        }),
      );

  @override
  Future<Either<Failure, SupportTicket>> getTicket(String reference) => _scoped(
    (profile, session) => request(() async {
      if (!SupportTicketModel.numberPattern.hasMatch(reference)) {
        throw const FormatException('Invalid ticket ID');
      }
      final ticket = SupportTicketModel.ticket(
        _body(await remote.ticket(reference, session))['data'],
        owner: profile.userId!,
        authorName: profile.name,
        avatar: profile.avatar,
      );
      if (ticket.id != reference) {
        throw const FormatException('Unexpected ticket');
      }
      return ticket;
    }),
  );

  @override
  Future<Either<Failure, SupportScreenshot>> getScreenshot(
    String id,
  ) => _scoped(
    (_, session) => request(() async {
      if (!SupportTicketModel.numberPattern.hasMatch(id)) {
        throw const FormatException('Invalid ticket ID');
      }
      // Use the authenticated same-origin endpoint, never an arbitrary attachment URL.
      final response = await remote.screenshot(id, session);
      final binary = apiBody(response);
      if (binary is! ResponseBody) throw const FormatException('Missing image');
      final image = SupportScreenshot(
        name: 'screenshot',
        bytes: await readBoundedBytes(
          binary.stream,
          maxBytes: SupportScreenshot.maxBytes,
          current: () =>
              auth.revision == session[AuthInterceptor.expectedRevision],
        ),
      );
      if (image.contentType == null) {
        throw const FormatException('Invalid screenshot');
      }
      return image;
    }),
  );

  @override
  Future<Either<Failure, SupportTicket>> createTicket(
    SupportTicketInput input, {
    SupportScreenshot? screenshot,
  }) async {
    final message = input.message.trim();
    if (message.isEmpty ||
        message.runes.length > SupportTicketInput.maxMessageLength ||
        (screenshot != null && screenshot.contentType == null)) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.wrongInput));
    }
    return _scoped(
      (profile, session) => request(() async {
        final response = screenshot == null
            ? await remote.submitTicket({
                'topic': input.topic.wire,
                if (input.subject.trim().isNotEmpty)
                  'subject': input.subject.trim(),
                'body': message,
              }, session)
            : await remote.submitTicketWithScreenshot(
                _buildTicketFormData(input, message, screenshot),
                session,
              );
        return SupportTicketModel.ticket(
          _body(response, creation: true)['data'],
          owner: profile.userId!,
        );
      }),
    );
  }

  @override
  Future<Either<Failure, bool>> markRead(String id) => _scoped(
    (_, session) => request(() async {
      if (!SupportTicketModel.numberPattern.hasMatch(id)) {
        throw const FormatException();
      }
      final data = row(_body(await remote.markRead(id, session))['data']);
      if (data['id'] != null && data['id'].toString() != id) {
        throw const FormatException();
      }
      return data['has_new_reply'] == false && data['unread_count'] == 0;
    }),
  );

  @override
  Future<Either<Failure, SupportTicket>> reply(
    SupportTicket ticket,
    String body, {
    SupportReplyFile? attachment,
  }) async {
    final text = body.trim();
    if (!ticket.canReply ||
        !SupportTicketModel.numberPattern.hasMatch(ticket.id) ||
        (text.isEmpty && attachment == null) ||
        text.runes.length > SupportTicketInput.maxMessageLength ||
        (attachment != null && attachment.contentType == null)) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.wrongInput));
    }
    return _scoped(
      (profile, session) => request(() async {
        final form = FormData.fromMap({
          if (text.isNotEmpty) 'body': text,
          if (attachment != null)
            'attachment': MultipartFile.fromBytes(
              attachment.bytes,
              filename: attachment.name,
              contentType: DioMediaType.parse(attachment.contentType!),
            ),
        });
        final response = _body(
          await remote.reply(ticket.id, form, session),
          creation: true,
        );
        final sent = SupportTicketModel.message(
          row(response['data']),
          ticket.id,
        );
        final updated = row(response['ticket']);
        if (!sent.mine ||
            updated['id'] != null && updated['id'].toString() != ticket.id ||
            updated['user_id'] != null &&
                updated['user_id'] != profile.userId) {
          throw const FormatException('Mismatched ticket');
        }
        return ticket.updated(
          reply: sent,
          status: SupportTicketModel.statusOf(updated),
          canReply: updated['can_reply'] as bool?,
        );
      }),
    );
  }

  @override
  Future<Either<Failure, Uint8List>> attachment(
    String id,
    SupportAttachment file,
  ) => _scoped(
    (_, session) => request(() async {
      const limit = 25 * 1024 * 1024;
      if (!SupportTicketModel.numberPattern.hasMatch(id) ||
          !SupportTicketModel.numberPattern.hasMatch(file.messageId) ||
          !SupportAttachment.safeName(file.name) ||
          file.size <= 0 ||
          file.size > limit) {
        throw const FormatException();
      }
      final data = apiBody(
        await remote.attachment(id, file.messageId, session),
      );
      if (data is! ResponseBody) throw const FormatException();
      final bytes = await readBoundedBytes(
        data.stream,
        maxBytes: file.size,
        current: () =>
            auth.revision == session[AuthInterceptor.expectedRevision],
      );
      if (bytes.length != file.size) {
        throw const FormatException('Incomplete attachment');
      }
      return bytes;
    }),
  );

  FormData _buildTicketFormData(
    SupportTicketInput input,
    String message,
    SupportScreenshot screenshot,
  ) {
    final formData = FormData();
    FileUtils.addField(formData, 'topic', input.topic.wire);
    FileUtils.addField(formData, 'subject', input.subject);
    FileUtils.addField(formData, 'body', message);

    // Reuse the validated in-memory image, even if the picker cache expires.
    final mime = DioMediaType.parse(screenshot.contentType!);
    final name = screenshot.name.trim();
    final validName =
        !name.contains(RegExp(r'[/\\"\x00-\x1f\x7f]')) &&
        MultipartFile.lookupMediaType(name)?.mimeType == mime.mimeType;
    formData.files.add(
      MapEntry(
        'screenshot',
        MultipartFile.fromBytes(
          screenshot.bytes,
          filename: validName ? name : 'screenshot.${mime.subtype}',
          contentType: mime,
        ),
      ),
    );
    return formData;
  }
}
