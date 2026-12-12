import 'package:injectable/injectable.dart';

import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../domain/entities/registration_details.dart';
import '../../domain/repositories/registration_repository.dart';
import 'registration_request_cubit.dart';

@injectable
class CreateAccountCubit extends RegistrationRequestCubit {
  CreateAccountCubit(this._repository, AuthCubit auth) : super(auth);
  final RegistrationRepository _repository;

  Future<void> register(RegistrationDetails details) async {
    if (!details.acceptedTerms) return;
    await runRegistration(() => _repository.register(details));
  }

  Future<void> registerWithUaePass({required bool acceptedTerms}) async {
    if (!acceptedTerms) return;
    await runRegistration(
      () => _repository.registerWithUaePass(acceptedTerms: acceptedTerms),
    );
  }
}
