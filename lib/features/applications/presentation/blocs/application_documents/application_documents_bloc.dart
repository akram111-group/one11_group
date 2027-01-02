import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/domain/entities/failures.dart';
import '../../../data/repositories/application_files.dart';
import '../../../domain/entities/application.dart';

part 'application_documents_event.dart';
part 'application_documents_state.dart';

@injectable
class ApplicationDocumentsBloc
    extends Bloc<ApplicationDocumentsEvent, ApplicationDocumentsState> {
  ApplicationDocumentsBloc({required this.applicationFiles})
    : super(const ApplicationDocumentsInitial()) {
    on<ApplicationDocumentDownloadRequested>(
      _onApplicationDocumentDownloadRequested,
    );
    on<ApplicationDocumentUploadRequested>(
      _onApplicationDocumentUploadRequested,
    );
    on<ApplicationDocumentReleased>(_onApplicationDocumentReleased);
  }

  final ApplicationFiles applicationFiles;
  bool get current => applicationFiles.current;
  Future<void> _onApplicationDocumentDownloadRequested(
    ApplicationDocumentDownloadRequested event,
    Emitter<ApplicationDocumentsState> emit,
  ) async {
    if (isClosed ||
        state is ApplicationDocumentsLoading ||
        !applicationFiles.current) {
      return;
    }
    emit(const ApplicationDocumentsLoading());
    final result = await applicationFiles.download(
      event.applicationId,
      event.document,
    );
    if (isClosed || emit.isDone || !applicationFiles.current) return;
    result.fold(
      (failure) => emit(ApplicationDocumentsFailure(failure)),
      (file) => emit(ApplicationDocumentDownloaded(file)),
    );
  }

  Future<void> _onApplicationDocumentUploadRequested(
    ApplicationDocumentUploadRequested event,
    Emitter<ApplicationDocumentsState> emit,
  ) async {
    if (isClosed ||
        state is ApplicationDocumentsLoading ||
        !applicationFiles.current) {
      return;
    }
    emit(const ApplicationDocumentsLoading());
    final result = await applicationFiles.upload(
      event.applicationId,
      event.file,
      document: event.document,
      task: event.task,
    );
    if (isClosed || emit.isDone || !applicationFiles.current) return;
    result.fold(
      (failure) => emit(ApplicationDocumentsFailure(failure)),
      (_) => emit(const ApplicationDocumentUploaded()),
    );
  }

  Future<void> _onApplicationDocumentReleased(
    ApplicationDocumentReleased event,
    Emitter<ApplicationDocumentsState> emit,
  ) async {
    if (state is ApplicationDocumentDownloaded) {
      emit(const ApplicationDocumentsInitial());
    }
  }
}
