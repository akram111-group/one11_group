import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/calculator_applicant.dart';
import '../../../domain/repositories/calculator_repository.dart';

part 'calculator_applicant_event.dart';
part 'calculator_applicant_state.dart';

@injectable
class CalculatorApplicantBloc
    extends Bloc<CalculatorApplicantEvent, CalculatorApplicantState> {
  CalculatorApplicantBloc({required this.calculatorRepository})
    : super(const CalculatorApplicantInitial()) {
    on<CalculatorApplicantRequested>(_onRequested);
    on<CalculatorApplicantNationalitySelected>(_onNationalitySelected);
    on<CalculatorApplicantAgeChanged>(_onAgeChanged);
  }

  final CalculatorRepository calculatorRepository;

  Future<void> _onRequested(
    CalculatorApplicantRequested event,
    Emitter<CalculatorApplicantState> emit,
  ) async {
    final programmeId = event.programmeId;
    final draft = event.draft;

    if (isClosed || state is CalculatorApplicantLoading) return;
    final previous = state.data?.draft ?? draft;
    emit(CalculatorApplicantLoading(state.data));
    final result = (await calculatorRepository.getApplicantOptions(programmeId))
        .map((options) {
          final id = previous?.nationalityId ?? options.initialNationalityId;
          return CalculatorApplicantSelection(
            options,
            CalculatorApplicantDraft(
              nationalityId: options.nationalities.any((n) => n.id == id)
                  ? id
                  : null,
              age: (previous?.age ?? options.initialAge).clamp(
                options.minimumAge,
                options.maximumAge,
              ),
            ),
          );
        });
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(CalculatorApplicantFailure(failure, state.data)),
      (data) => emit(CalculatorApplicantSuccessful(data)),
    );
  }

  void _onNationalitySelected(
    CalculatorApplicantNationalitySelected event,
    Emitter<CalculatorApplicantState> emit,
  ) {
    final id = event.id;

    final data = state.data;
    if (data == null || !data.options.nationalities.any((n) => n.id == id)) {
      return;
    }
    _update(
      emit,
      CalculatorApplicantDraft(nationalityId: id, age: data.draft.age),
    );
  }

  void _onAgeChanged(
    CalculatorApplicantAgeChanged event,
    Emitter<CalculatorApplicantState> emit,
  ) {
    final delta = event.delta;

    final data = state.data;
    if (data == null) return;
    final age = data.draft.age + delta;
    if (age < data.options.minimumAge || age > data.options.maximumAge) return;
    _update(
      emit,
      CalculatorApplicantDraft(
        nationalityId: data.draft.nationalityId,
        age: age,
      ),
    );
  }

  void _update(
    Emitter<CalculatorApplicantState> emit,
    CalculatorApplicantDraft draft,
  ) {
    if (isClosed || state is CalculatorApplicantLoading || state.data == null) {
      return;
    }
    emit(
      CalculatorApplicantSuccessful(
        CalculatorApplicantSelection(state.data!.options, draft),
      ),
    );
  }
}
