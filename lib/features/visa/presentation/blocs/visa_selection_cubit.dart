import 'package:injectable/injectable.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../domain/entities/visa_selection.dart';
import '../../domain/repositories/visa_repository.dart';

class VisaSelectionData {
  const VisaSelectionData(this.options, this.selection);
  final VisaOptions options;
  final VisaSelection selection;
  VisaCountry? country(VisaField field) => options
      .choices(field)
      .where((country) => country.id == selection.id(field))
      .firstOrNull;
  VisaCheckRequest? get request {
    final passport = country(VisaField.passport),
        destination = country(VisaField.destination);
    if (passport == null || destination == null) return null;
    return VisaCheckRequest(
      passport: passport,
      destination: destination,
      residencyPermit: country(VisaField.residency),
    );
  }
}

@injectable
class VisaSelectionCubit extends RequestCubit<VisaSelectionData> {
  VisaSelectionCubit(this._repository);
  final VisaRepository _repository;
  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    final previous = state.data?.selection;
    await run(
      () async => (await _repository.getOptions()).map((options) {
        String? valid(VisaField field, String? id) =>
            options.choices(field).any((country) => country.id == id)
            ? id
            : null;
        return VisaSelectionData(
          options,
          VisaSelection(
            passportId: valid(
              VisaField.passport,
              previous == null
                  ? options.initialPassportId
                  : previous.passportId,
            ),
            destinationId: valid(
              VisaField.destination,
              previous == null
                  ? options.initialDestinationId
                  : previous.destinationId,
            ),
            residencyId: valid(VisaField.residency, previous?.residencyId),
          ),
        );
      }),
    );
  }

  void select(VisaField field, String? id) {
    final data = state.data;
    if (isClosed || data == null || state.status == RequestStatus.loading) {
      return;
    }
    if (id == null
        ? field != VisaField.residency
        : !data.options.choices(field).any((country) => country.id == id)) {
      return;
    }
    if (data.selection.id(field) == id) return;
    final old = data.selection;
    emit(
      RequestState(
        status: RequestStatus.success,
        data: VisaSelectionData(
          data.options,
          VisaSelection(
            passportId: field == VisaField.passport ? id : old.passportId,
            destinationId: field == VisaField.destination
                ? id
                : old.destinationId,
            residencyId: field == VisaField.residency ? id : old.residencyId,
          ),
        ),
      ),
    );
  }
}
