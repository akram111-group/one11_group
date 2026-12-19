import 'package:injectable/injectable.dart';
import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../safety_box/domain/entities/safety_box_pin_status.dart';
import '../../domain/entities/safety_box_pin.dart';
import '../../domain/repositories/account_repository.dart';

@injectable
class SafetyBoxPinCubit extends RequestCubit<SafetyBoxPinStatus> {
  SafetyBoxPinCubit(this._repository);
  final AccountRepository _repository;
  Future<void> save(SafetyBoxPin pin) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(() async {
      final result = await _repository.saveSafetyBoxPin(pin);
      return result.flatMap(
        (status) => status == SafetyBoxPinStatus.configured
            ? Right(status)
            : const Left(
                ServerFailure(errorCode: ServerErrorCode.serviceUnavailable),
              ),
      );
    });
  }
}
