import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/visa_requirements.dart';
import '../../domain/entities/visa_selection.dart';
import '../../domain/repositories/visa_repository.dart';

@injectable
class VisaRequirementsCubit extends RequestCubit<VisaRequirementsOutcome> {
  VisaRequirementsCubit(this._repository);
  final VisaRepository _repository;
  Future<void> load(VisaCheckRequest request) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    await run(() => _repository.getRequirements(request));
  }
}
