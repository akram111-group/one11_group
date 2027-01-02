import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/service_detail.dart';
import '../../../domain/repositories/service_detail_repository.dart';

part 'service_detail_event.dart';
part 'service_detail_state.dart';

@injectable
class ServiceDetailBloc extends Bloc<ServiceDetailEvent, ServiceDetailState> {
  ServiceDetailBloc({required this.serviceDetailRepository})
    : super(const ServiceDetailInitial()) {
    on<ServiceDetailRequested>(_onRequested);
  }

  final ServiceDetailRepository serviceDetailRepository;
  int _requestRevision = 0;

  Future<void> _onRequested(
    ServiceDetailRequested event,
    Emitter<ServiceDetailState> emit,
  ) async {
    final slug = event.slug;

    final revision = ++_requestRevision;
    emit(ServiceDetailLoading(state.data));
    final result = await serviceDetailRepository.getDetail(slug);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold(
      (failure) => emit(ServiceDetailFailure(failure, state.data)),
      (data) => emit(ServiceDetailSuccessful(data)),
    );
  }
}
