import 'package:injectable/injectable.dart';

import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/registration_details.dart';
import '../../domain/repositories/registration_repository.dart';
import 'registration_request_cubit.dart';

@injectable
class CreateAccountCubit extends RegistrationRequestCubit {
  CreateAccountCubit(this._repository, AuthCubit auth) : super(auth);
  final RegistrationRepository _repository;
  DateTime? _retryAt;
  DateTime? get retryAt => _retryAt;

  Future<void> register(RegistrationDetails details) async {
    if (!details.acceptedTerms ||
        (_retryAt?.isAfter(DateTime.now()) ?? false)) {
      return;
    }
    await runRegistration(() async {
      final result = await _repository.register(details);
      if (!isClosed) {
        result.fold((failure) {
          if (failure is ServerFailure &&
              failure.errorCode == ServerErrorCode.tooManyRequests) {
            final wait = failure.retryAfter ?? const Duration(minutes: 1);
            _retryAt = DateTime.now().add(
              wait < const Duration(minutes: 1)
                  ? const Duration(minutes: 1)
                  : wait,
            );
          }
        }, (_) {});
      }
      return result;
    });
  }

  Future<void> registerWithUaePass({required bool acceptedTerms}) async {
    if (!acceptedTerms) return;
    await runRegistration(
      () => _repository.registerWithUaePass(acceptedTerms: acceptedTerms),
    );
  }
}
