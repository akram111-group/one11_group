import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/safety_box_pin_status.dart';
import '../../domain/repositories/safety_box_repository.dart';

@injectable
class SafetyBoxAccessCubit extends RequestCubit<SafetyBoxPinStatus> {
  SafetyBoxAccessCubit(this._repository);
  final SafetyBoxRepository _repository;

  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(_repository.getPinStatus);
  }
}
