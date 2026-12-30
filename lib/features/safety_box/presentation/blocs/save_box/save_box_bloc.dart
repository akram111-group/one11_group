import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../../account/domain/entities/safety_box_pin.dart';
import '../../../domain/entities/save_box_file.dart';
import '../../../domain/repositories/save_box_repository.dart';

part 'save_box_event.dart';
part 'save_box_state.dart';

@injectable
class SaveBoxBloc extends Bloc<SaveBoxEvent, SaveBoxState> {
  SaveBoxBloc({required this.repository}) : super(const SaveBoxInitial()) {
    on<SaveBoxOpenRequested>(_onOpenRequested);
    on<SaveBoxUploadRequested>(_onUploadRequested);
    on<SaveBoxDeleteRequested>(_onDeleteRequested);
    on<SaveBoxPinResetRequested>(_onPinResetRequested);
    on<SaveBoxFileRequested>(_onFileRequested);
    on<SaveBoxLocked>(_onLocked);
  }

  int _requestRevision = 0;
  final SaveBoxRepository repository;
  bool resettingPin = false;
  bool get busy => state is SaveBoxLoading;

  Future<void> _onOpenRequested(
    SaveBoxOpenRequested event,
    Emitter<SaveBoxState> emit,
  ) async {
    final pin = event.pin;

    if (isClosed || busy || !RegExp(r'^[0-9]{4}$').hasMatch(pin)) return;
    resettingPin = false;
    final requestRevision = ++_requestRevision;
    emit(SaveBoxLoading(state.data));
    final result = (await repository.open(
      SafetyBoxPin(pin),
    )).map((files) => SaveBoxContent(unlocked: true, files: files));
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(SaveBoxFailure(failure, state.data)),
      (data) => emit(SaveBoxSuccessful(data)),
    );
  }

  Future<void> _onUploadRequested(
    SaveBoxUploadRequested event,
    Emitter<SaveBoxState> emit,
  ) async {
    final file = event.file;

    if (isClosed || busy || state.data?.unlocked != true) return;
    resettingPin = false;
    final requestRevision = ++_requestRevision;
    emit(SaveBoxLoading(state.data));
    final result = (await repository.upload(
      file,
    )).map((files) => SaveBoxContent(unlocked: true, files: files));
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(SaveBoxFailure(failure, state.data)),
      (data) => emit(SaveBoxSuccessful(data)),
    );
  }

  Future<void> _onDeleteRequested(
    SaveBoxDeleteRequested event,
    Emitter<SaveBoxState> emit,
  ) async {
    final id = event.id;

    if (isClosed || busy || state.data?.unlocked != true) return;
    resettingPin = false;
    final requestRevision = ++_requestRevision;
    emit(SaveBoxLoading(state.data));
    final result = (await repository.delete(
      id,
    )).map((files) => SaveBoxContent(unlocked: true, files: files));
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(SaveBoxFailure(failure, state.data)),
      (data) => emit(SaveBoxSuccessful(data)),
    );
  }

  Future<void> _onPinResetRequested(
    SaveBoxPinResetRequested event,
    Emitter<SaveBoxState> emit,
  ) async {
    if (isClosed || busy) return;
    resettingPin = true;
    final previous = state.data ?? const SaveBoxContent();
    final requestRevision = ++_requestRevision;
    emit(SaveBoxLoading(state.data));
    final result = (await repository.requestPinReset()).map((_) => previous);
    if (isClosed || emit.isDone || requestRevision != _requestRevision) return;
    result.fold(
      (failure) => emit(SaveBoxFailure(failure, state.data)),
      (data) => emit(SaveBoxSuccessful(data)),
    );
  }

  Future<void> _onFileRequested(
    SaveBoxFileRequested event,
    Emitter<SaveBoxState> emit,
  ) async {
    final data = state.data;
    if (busy || data == null || !data.unlocked) return;
    final file = data.files.where((f) => f.id == event.id).firstOrNull;
    if (file == null) return;
    resettingPin = false;
    final revision = ++_requestRevision;
    emit(SaveBoxLoading(data));
    final result = await repository.download(file.id);
    if (isClosed || emit.isDone || revision != _requestRevision) return;
    result.fold((failure) => emit(SaveBoxFailure(failure, data)), (bytes) {
      emit(SaveBoxFileReady(data, file, event.action, bytes));
      emit(SaveBoxSuccessful(data));
    });
  }

  void _onLocked(SaveBoxLocked event, Emitter<SaveBoxState> emit) {
    repository.lock();
    ++_requestRevision;
    emit(const SaveBoxInitial());
  }

  @override
  Future<void> close() {
    repository.lock();
    return super.close();
  }
}
