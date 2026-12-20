import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/sign_in_result.dart';
import '../../domain/repositories/verification_repository.dart';
import 'authentication_request_cubit.dart';

@injectable
class VerificationCubit extends AuthenticationRequestCubit {
  VerificationCubit(
    this._repository,
    AuthCubit auth,
    @factoryParam this.challenge,
  ) : super(auth);
  final VerificationRepository _repository;
  final SignInVerificationRequired challenge;
  bool resending = false;

  Future<void> verify(String code) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    resending = false;
    await runAuthentication(
      () async => (await _repository.verify(
        challenge,
        code,
      )).map((tokens) => SignInAuthenticated(tokens)),
    );
  }

  Future<void> resend() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    resending = true;
    await runAuthentication(
      () async => (await _repository.resend(challenge)).map((_) => challenge),
    );
  }
}
