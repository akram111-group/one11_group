import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/password_change.dart';
import '../../domain/entities/pin_reset_token.dart';
import '../../domain/entities/safety_box_pin.dart';
import '../../domain/repositories/account_security_repository.dart';

@injectable
class AccountSecurityCubit extends RequestCubit<Unit> {
  AccountSecurityCubit(this.repository);
  final AccountSecurityRepository repository;
  Future<void> _submit(Future<Either<Failure, Unit>> Function() request) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(request);
  }

  Future<void> changePassword(PasswordChange input) =>
      _submit(() => repository.changePassword(input));
  Future<void> changePin(SafetyBoxPin current, SafetyBoxPin replacement) =>
      _submit(
        () async =>
            (await repository.changePin(current, replacement)).map((_) => unit),
      );
  Future<void> confirmReset(PinResetToken token) => _submit(
    () async => (await repository.confirmPinReset(token)).map((_) => unit),
  );
}
