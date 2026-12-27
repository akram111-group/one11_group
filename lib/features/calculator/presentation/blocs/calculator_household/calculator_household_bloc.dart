import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../domain/entities/calculator_household.dart';
import '../../../domain/repositories/calculator_repository.dart';

part 'calculator_household_event.dart';
part 'calculator_household_state.dart';

@injectable
class CalculatorHouseholdBloc
    extends Bloc<CalculatorHouseholdEvent, CalculatorHouseholdState> {
  CalculatorHouseholdBloc({required this.calculatorRepository})
    : super(const CalculatorHouseholdInitial()) {
    on<CalculatorHouseholdRequested>(_onRequested);
    on<CalculatorHouseholdCountChanged>(_onCountChanged);
    on<CalculatorHouseholdMemberEdited>(_onMemberEdited);
  }

  final CalculatorRepository calculatorRepository;

  Future<void> _onRequested(
    CalculatorHouseholdRequested event,
    Emitter<CalculatorHouseholdState> emit,
  ) async {
    final programmeId = event.programmeId;
    final draft = event.draft;

    if (isClosed || state is CalculatorHouseholdLoading) return;
    final previous = state.data?.draft ?? draft;
    emit(CalculatorHouseholdLoading(state.data));
    final result = (await calculatorRepository.getHouseholdOptions(programmeId))
        .map((options) {
          final source = previous ?? options.initialDraft;
          return CalculatorHouseholdSelection(
            options,
            CalculatorHouseholdDraft({
              for (final member in CalculatorFamilyMember.values)
                member: source
                    .count(member)
                    .clamp(0, options.maximumCounts[member] ?? 0),
            }, details: source.details),
          );
        });
    if (isClosed || emit.isDone) return;
    result.fold(
      (failure) => emit(CalculatorHouseholdFailure(failure, state.data)),
      (data) => emit(CalculatorHouseholdSuccessful(data)),
    );
  }

  void _onCountChanged(
    CalculatorHouseholdCountChanged event,
    Emitter<CalculatorHouseholdState> emit,
  ) {
    final member = event.member;
    final delta = event.delta;

    final data = state.data;
    if (isClosed || state is CalculatorHouseholdLoading || data == null) {
      return;
    }
    final value = data.draft.count(member) + delta;
    if (value < 0 || value > (data.options.maximumCounts[member] ?? 0)) return;
    emit(
      CalculatorHouseholdSuccessful(
        CalculatorHouseholdSelection(
          data.options,
          CalculatorHouseholdDraft({
            ...data.draft.counts,
            member: value,
          }, details: {...data.draft.details}..remove((member, value))),
        ),
      ),
    );
  }

  void _onMemberEdited(
    CalculatorHouseholdMemberEdited event,
    Emitter<CalculatorHouseholdState> emit,
  ) {
    final group = event.group;
    final index = event.index;
    final member = event.member;

    final data = state.data;
    if (data == null ||
        index >= data.draft.count(group) ||
        member.group != group) {
      return;
    }
    emit(
      CalculatorHouseholdSuccessful(
        CalculatorHouseholdSelection(
          data.options,
          CalculatorHouseholdDraft(
            data.draft.counts,
            details: {...data.draft.details, (group, index): member},
          ),
        ),
      ),
    );
  }
}
