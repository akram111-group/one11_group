import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/calculator_household.dart';
import '../../domain/repositories/calculator_repository.dart';

class CalculatorHouseholdSelection {
  const CalculatorHouseholdSelection(this.options, this.draft);
  final CalculatorHouseholdOptions options;
  final CalculatorHouseholdDraft draft;
}

@injectable
class CalculatorHouseholdCubit
    extends RequestCubit<CalculatorHouseholdSelection> {
  CalculatorHouseholdCubit(this._repository);
  final CalculatorRepository _repository;
  Future<void> load(
    String programmeId, {
    CalculatorHouseholdDraft? draft,
  }) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    final previous = state.data?.draft ?? draft;
    await run(
      () async =>
          (await _repository.getHouseholdOptions(programmeId)).map((options) {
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
          }),
    );
  }

  void change(CalculatorFamilyMember member, int delta) {
    final data = state.data;
    if (isClosed || state.status == RequestStatus.loading || data == null) {
      return;
    }
    final value = data.draft.count(member) + delta;
    if (value < 0 || value > (data.options.maximumCounts[member] ?? 0)) return;
    emit(
      RequestState(
        status: RequestStatus.success,
        data: CalculatorHouseholdSelection(
          data.options,
          CalculatorHouseholdDraft({
            ...data.draft.counts,
            member: value,
          }, details: {...data.draft.details}..remove((member, value))),
        ),
      ),
    );
  }

  void edit(CalculatorFamilyMember group, int index, RelativeDetails member) {
    final data = state.data;
    if (data == null ||
        index >= data.draft.count(group) ||
        member.group != group) {
      return;
    }
    emit(
      RequestState(
        status: RequestStatus.success,
        data: CalculatorHouseholdSelection(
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
