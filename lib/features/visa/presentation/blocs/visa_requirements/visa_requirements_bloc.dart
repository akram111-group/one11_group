import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/visa_requirements.dart';
import '../../../domain/entities/visa_selection.dart';
import '../../../domain/repositories/visa_repository.dart';

part 'visa_requirements_event.dart';
part 'visa_requirements_state.dart';

@injectable
class VisaRequirementsBloc
    extends Bloc<VisaRequirementsEvent, VisaRequirementsState> {
  VisaRequirementsBloc({required this.visaRepository})
    : super(const VisaRequirementsInitial()) {
    on<VisaRequirementsRequested>(_onRequested);
  }

  final VisaRepository visaRepository;

  Future<void> _onRequested(
    VisaRequirementsRequested event,
    Emitter<VisaRequirementsState> emit,
  ) async {
    final request = event.request;

    if (isClosed || state is VisaRequirementsLoading) return;
    emit(const VisaRequirementsLoading());
    final result = await visaRepository.getRequirements(request);
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) {
        // Timatic errors can include raw upstream messages and request details.
        final displayFailure = switch (failure) {
          ServerFailure(errorCode: ServerErrorCode.serverError) =>
            ServerFailure(
              errorCode: ServerErrorCode.serviceUnavailable,
              statusCode: failure.statusCode,
              retryAfter: failure.retryAfter,
            ),
          _ => failure,
        };
        emit(VisaRequirementsFailure(request, displayFailure));
      },
      (data) => emit(switch (data) {
        VisaRequirements() => VisaRequirementsSuccessful(request, data),
        VisaRequirementsUnavailable() => VisaRequirementsEmpty(request),
      }),
    );
  }
}
