import 'package:injectable/injectable.dart';

import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../domain/entities/uae_pass_sign_up_details.dart';
import '../../domain/repositories/uae_pass_sign_up_repository.dart';
import 'registration_request_cubit.dart';

@injectable
class UaePassSignUpCubit extends RegistrationRequestCubit {
  UaePassSignUpCubit(this._repository, AuthCubit auth) : super(auth);
  final UaePassSignUpRepository _repository;

  Future<void> register(UaePassSignUpDetails details) async {
    if (!details.acceptedTerms) return;
    await runRegistration(() => _repository.register(details));
  }
}
