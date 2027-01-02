import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../../core/presentation/blocs/auth/auth_bloc.dart';
import '../../../domain/entities/visa_selection.dart';
import '../../../domain/repositories/visa_nationality_repository.dart';
import '../../../domain/repositories/visa_repository.dart';

part 'visa_selection_event.dart';
part 'visa_selection_state.dart';

@injectable
class VisaSelectionBloc extends Bloc<VisaSelectionEvent, VisaSelectionState> {
  VisaSelectionBloc({required this.visaRepository, this.nationality, this.auth})
    : super(const VisaSelectionInitial()) {
    on<VisaSelectionRequested>(_onRequested);
    on<VisaCountrySelected>(_onVisaCountrySelected);
  }

  int _requestRevision = 0;
  final VisaRepository visaRepository;
  final VisaNationalityRepository? nationality;
  final AuthBloc? auth;
  int? _loadedRevision;
  bool savedNationality = false;

  Future<void> _onRequested(
    VisaSelectionRequested event,
    Emitter<VisaSelectionState> emit,
  ) async {
    if (isClosed || state is VisaSelectionLoading) return;
    if (auth?.state == AuthStatus.unknown) {
      try {
        await auth!.restore();
      } on Exception {
        if (!isClosed) {
          emit(VisaSelectionFailure(const CacheFailure(), state.data));
        }
        return;
      }
    }
    if (isClosed) return;
    final revision = auth?.revision;
    final previous = _loadedRevision == revision ? state.data?.selection : null;
    if (previous == null && state.data != null) {
      ++_requestRevision;
      emit(const VisaSelectionInitial());
    }
    savedNationality = false;
    final signedIn = auth?.state == AuthStatus.authenticated;
    final requestRevision = ++_requestRevision;
    emit(VisaSelectionLoading(state.data));
    Future<Either<Failure, VisaSelectionData>> request() async {
      final optionsResult = await visaRepository.getOptions();
      return optionsResult.fold<Future<Either<Failure, VisaSelectionData>>>(
        (failure) async => Left(failure),
        (options) async {
          final saved = signedIn && nationality != null
              ? await nationality!.load()
              : const Right<Failure, String?>(null);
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
                  previous?.passportId ??
                      savedCode ??
                      options.initialPassportId,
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
    }

    final result = await request();
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(VisaSelectionFailure(failure, state.data)),
      (data) => emit(VisaSelectionSuccessful(data)),
    );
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

  Future<void> _onVisaCountrySelected(
    VisaCountrySelected event,
    Emitter<VisaSelectionState> emit,
  ) async {
    final field = event.field;
    final id = event.id;

    final data = state.data;
    if (isClosed || data == null || state is VisaSelectionLoading) {
      return;
    }
    if (auth?.revision != _loadedRevision) {
      await _onRequested(VisaSelectionRequested(), emit);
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
      final requestRevision = ++_requestRevision;
      emit(VisaSelectionLoading(state.data));
      Future<Either<Failure, VisaSelectionData>> request() async {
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
      }

      final result = await request();
      if (isClosed || emit.isDone || requestRevision != _requestRevision) {
        return;
      }
      result.fold(
        (failure) => emit(VisaSelectionFailure(failure, state.data)),
        (data) => emit(VisaSelectionSuccessful(data)),
      );
    } else {
      emit(VisaSelectionSuccessful(_changed(data, field, id)));
    }
  }
}
