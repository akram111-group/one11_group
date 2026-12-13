import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/calculator_applicant.dart';
import '../../domain/repositories/calculator_repository.dart';

class CalculatorApplicantSelection {
  const CalculatorApplicantSelection(this.options, this.draft);
  final CalculatorApplicantOptions options;
  final CalculatorApplicantDraft draft;
  CalculatorNationality? get nationality => options.nationalities
      .where((n) => n.id == draft.nationalityId)
      .firstOrNull;
}

@injectable
class CalculatorApplicantCubit
    extends RequestCubit<CalculatorApplicantSelection> {
  CalculatorApplicantCubit(this._repository);
  final CalculatorRepository _repository;
  Future<void> load(
    String programmeId, {
    CalculatorApplicantDraft? draft,
  }) async {
    if (isClosed || state.status == RequestStatus.loading) return;
    final previous = state.data?.draft ?? draft;
    await run(
      () async =>
          (await _repository.getApplicantOptions(programmeId)).map((options) {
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
          }),
    );
  }

  void selectNationality(String id) {
    final data = state.data;
    if (data == null || !data.options.nationalities.any((n) => n.id == id)) {
      return;
    }
    _update(CalculatorApplicantDraft(nationalityId: id, age: data.draft.age));
  }

  void changeAge(int delta) {
    final data = state.data;
    if (data == null) return;
    final age = data.draft.age + delta;
    if (age < data.options.minimumAge || age > data.options.maximumAge) return;
    _update(
      CalculatorApplicantDraft(
        nationalityId: data.draft.nationalityId,
        age: age,
      ),
    );
  }

  void _update(CalculatorApplicantDraft draft) {
    if (isClosed ||
        state.status == RequestStatus.loading ||
        state.data == null) {
      return;
    }
    emit(
      RequestState(
        status: RequestStatus.success,
        data: CalculatorApplicantSelection(state.data!.options, draft),
      ),
    );
  }
}
