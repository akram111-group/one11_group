import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/personal_details.dart';
import '../../../domain/entities/profile_photo_upload.dart';
import '../../../domain/repositories/account_repository.dart';

part 'personal_details_event.dart';
part 'personal_details_state.dart';

@injectable
class PersonalDetailsBloc
    extends Bloc<PersonalDetailsEvent, PersonalDetailsState> {
  PersonalDetailsBloc({required this.accountRepository})
    : super(const PersonalDetailsInitial()) {
    on<PersonalDetailsRequested>(_onRequested);
    on<PersonalDetailsSaveRequested>(_onSaveRequested);
  }

  final AccountRepository accountRepository;

  Future<void> _onRequested(
    PersonalDetailsRequested event,
    Emitter<PersonalDetailsState> emit,
  ) async {
    if (isClosed || state is PersonalDetailsLoading) return;
    emit(PersonalDetailsLoading(state.data));
    final result = await accountRepository.getPersonalDetails();
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(PersonalDetailsFailure(failure, state.data)),
      (data) => emit(PersonalDetailsSuccessful(data)),
    );
  }

  Future<void> _onSaveRequested(
    PersonalDetailsSaveRequested event,
    Emitter<PersonalDetailsState> emit,
  ) async {
    final details = event.details;
    final photo = event.photo;

    if (isClosed || state is PersonalDetailsLoading || state.data == null) {
      return;
    }
    emit(PersonalDetailsLoading(state.data));
    final result = await accountRepository.savePersonalDetails(
      details,
      photo: photo,
    );
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(PersonalDetailsFailure(failure, state.data)),
      (data) => emit(PersonalDetailsSuccessful(data)),
    );
  }
}
