import 'package:injectable/injectable.dart';
import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../../core/presentation/blocs/auth/auth_cubit.dart';
import '../../domain/repositories/visa_nationality_repository.dart';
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
  VisaSelectionCubit(this._repository, {this.nationality, this.auth});
  final VisaRepository _repository;
  final VisaNationalityRepository? nationality;
  final AuthCubit? auth;
  int? _loadedRevision;
  bool savedNationality = false;
  Future<void> load() async {
    if (isClosed || state.status == RequestStatus.loading) return;
    if (auth?.state == AuthStatus.unknown) {
      try {
        await auth!.restore();
      } on Exception {
        if (!isClosed) {
          emit(
            RequestState(
              status: RequestStatus.failure,
              data: state.data,
              failure: const CacheFailure(),
            ),
          );
        }
        return;
      }
    }
    if (isClosed) return;
    final revision = auth?.revision;
    final previous = _loadedRevision == revision ? state.data?.selection : null;
    if (previous == null && state.data != null) reset();
    savedNationality = false;
    final signedIn = auth?.state == AuthStatus.authenticated;
    await run(() async {
      final optionsResult = await _repository.getOptions();
      return optionsResult.fold<Future<Either<Failure, VisaSelectionData>>>(
        (failure) async => Left(failure),
        (options) async {
          final saved = signedIn && nationality != null
              ? await nationality!.load()
              : Right<Failure, String?>(options.initialPassportId);
          if (auth?.revision != revision) {
            return const Left(
              ServerFailure(errorCode: ServerErrorCode.cancelled),
            );
          }
          return saved.map((savedCode) {
            String? valid(VisaField field, String? id) =>
                options.choices(field).any((country) => country.id == id)
                ? id
                : null;
            _loadedRevision = revision;
            return VisaSelectionData(
              options,
              VisaSelection(
                passportId: valid(
                  VisaField.passport,
                  previous?.passportId ?? savedCode,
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
          });
        },
      );
    });
  }

  VisaSelectionData _changed(
    VisaSelectionData data,
    VisaField field,
    String? id,
  ) {
    final old = data.selection;
    return VisaSelectionData(
      data.options,
      VisaSelection(
        passportId: field == VisaField.passport ? id : old.passportId,
        destinationId: field == VisaField.destination ? id : old.destinationId,
        residencyId: field == VisaField.residency ? id : old.residencyId,
      ),
    );
  }

  Future<void> select(VisaField field, String? id) async {
    final data = state.data;
    if (isClosed || data == null || state.status == RequestStatus.loading) {
      return;
    }
    if (auth?.revision != _loadedRevision) {
      await load();
      return;
    }
    if (id == null
        ? field != VisaField.residency
        : !data.options.choices(field).any((country) => country.id == id)) {
      return;
    }
    if (data.selection.id(field) == id) return;
    savedNationality = false;
    if (field == VisaField.passport &&
        auth?.state == AuthStatus.authenticated &&
        nationality != null) {
      final revision = auth!.revision;
      await run(() async {
        final result = await nationality!.save(id!);
        if (auth!.revision != revision || isClosed) {
          return const Left(
            ServerFailure(errorCode: ServerErrorCode.cancelled),
          );
        }
        return result.map((canonical) {
          savedNationality = true;
          final supported = data.options.passports.any(
            (country) => country.id == canonical,
          );
          return _changed(data, field, supported ? canonical : null);
        });
      });
    } else {
      emit(
        RequestState(
          status: RequestStatus.success,
          data: _changed(data, field, id),
        ),
      );
    }
  }
}
