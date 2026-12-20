import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../account/domain/repositories/account_repository.dart';
import '../../domain/entities/safety_box_pin_status.dart';
import '../../domain/repositories/safety_box_repository.dart';

@LazySingleton(as: SafetyBoxRepository)
class SafetyBoxRepositoryImpl implements SafetyBoxRepository {
  SafetyBoxRepositoryImpl(this.account);
  final AccountRepository account;
  @override
  Future<Either<Failure, SafetyBoxPinStatus>> getPinStatus() async =>
      (await account.getOverview()).flatMap(
        (profile) => profile.pinStatus == null
            ? const Left(ServerFailure(errorCode: ServerErrorCode.invalidData))
            : Right(profile.pinStatus!),
      );
}
