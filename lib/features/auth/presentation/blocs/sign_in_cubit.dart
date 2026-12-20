import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../domain/entities/sign_in_credentials.dart';
import '../../domain/repositories/sign_in_repository.dart';
import 'authentication_request_cubit.dart';

@injectable
class SignInCubit extends AuthenticationRequestCubit {
  SignInCubit(this._repository, AuthCubit auth) : super(auth);
  final SignInRepository _repository;
  Future<void> signIn(SignInCredentials credentials) =>
      runAuthentication(() => _repository.signIn(credentials));
  Future<void> signInWithUaePass() =>
      runAuthentication(_repository.signInWithUaePass);
}
