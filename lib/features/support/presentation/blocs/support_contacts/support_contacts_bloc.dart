import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import '../../../../cms/domain/public_cms_repository.dart';
import '../../../data/services/support_contact_actions.dart';

part 'support_contacts_event.dart';
part 'support_contacts_state.dart';

@injectable
class SupportContactsBloc
    extends Bloc<SupportContactsEvent, SupportContactsState> {
  SupportContactsBloc({required this.repository})
    : super(const SupportContactsInitial()) {
    on<SupportContactsRequested>(_onRequested);
  }
  final PublicCmsRepository repository;
  Future<void> _onRequested(
    SupportContactsRequested event,
    Emitter<SupportContactsState> emit,
  ) async {
    if (state is SupportContactsLoading) return;
    emit(const SupportContactsLoading());
    final result = await repository.contacts();
    if (emit.isDone) return;
    result.fold(
      (_) => emit(const SupportContactsFailure()),
      (data) => emit(
        SupportContactsSuccessful(SupportContactConfig.fromFooter(data)),
      ),
    );
  }
}
