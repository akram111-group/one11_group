import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/calculator_estimate.dart';
import '../../domain/entities/calculator_household.dart';
import '../../domain/repositories/calculator_repository.dart';

@injectable
class CalculatorEstimateCubit extends RequestCubit<CalculatorEstimateOutcome> {
  CalculatorEstimateCubit(this._repository);
  final CalculatorRepository _repository;
  Future<void> load(CalculatorEstimateRequest request) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(() => _repository.getEstimate(request));
  }
}
