import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import 'package:retrofit/retrofit.dart';
import '../../../../core/data/models/base_response.dart';
import '../../../../core/data/repositories/base_repository_impl.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/domain/repositories/portal_access_repository.dart';
import '../../../../core/data/utils/network/interceptor/auth_interceptor.dart';
import '../../../account/domain/entities/account_overview.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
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
  final AuthCubit auth;
  final AccountRepository account;
  @override
  bool get supportsAttachments => false;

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
          if (!PortalFeature.support.allows(profile.roles)) {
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

  Object? _data(
    HttpResponse<BaseResponse<dynamic>> response, {
    bool creation = false,
  }) {
    if (response.response.statusCode != 200 ||
        response.data.error != null ||
        response.data.errorsMessage != null ||
        (creation && response.data.message?.trim().isNotEmpty != true)) {
      throw const FormatException('Invalid ticket response');
    }
    return response.data.data;
  }

  @override
  Future<Either<Failure, List<SupportTicket>>> getTickets() => _scoped(
    (_, session) => request(() async {
      final data = _data(await remote.tickets(session));
      if (data is! List) throw const FormatException('Invalid ticket list');
      final tickets = data
          .map((raw) => SupportTicketModel.ticket(raw))
          .toList();
      if (tickets.map((t) => t.id).toSet().length != tickets.length ||
          tickets.map((t) => t.reference).toSet().length != tickets.length) {
        throw const FormatException('Duplicate tickets');
      }
      return List.unmodifiable(tickets);
    }),
  );

  @override
  Future<Either<Failure, SupportTicket>> getTicket(String reference) => _scoped(
    (_, session) => request(() async {
      if (!SupportTicketModel.numberPattern.hasMatch(reference)) {
        throw const FormatException('Invalid ticket reference');
      }
      final data = _data(await remote.ticket(reference, session));
      final ticket = SupportTicketModel.ticket(data);
      if (ticket.reference != reference ||
          session[AuthInterceptor.expectedRevision] != auth.revision) {
        throw const FormatException('Ticket/session changed');
      }
      final comments = _data(await remote.comments(ticket.id, session));
      if (comments is! List) throw const FormatException('Invalid comments');
      return SupportTicketModel.ticket(data, commentData: comments);
    }),
  );

  @override
  Future<Either<Failure, SupportTicket>> createTicket(
    SupportTicketInput input, {
    SupportScreenshot? screenshot,
  }) async {
    if (screenshot != null ||
        input.message.trim().isEmpty ||
        input.message.runes.length > SupportTicketInput.maxMessageLength ||
        input.requestMessage.runes.length > 5000) {
      return const Left(ServerFailure(errorCode: ServerErrorCode.wrongInput));
    }
    return _scoped(
      (profile, session) => request(() async {
        final name = profile.name.trim();
        if (name.isEmpty || name.runes.length > 255) {
          throw const FormatException('Invalid account name');
        }
        return SupportTicketModel.ticket(
          _data(
            await remote.create({
              'name': name,
              'message': input.requestMessage,
            }, session),
            creation: true,
          ),
        );
      }),
    );
  }
}
