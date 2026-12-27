part of 'application_documents_bloc.dart';

sealed class ApplicationDocumentsState {
  const ApplicationDocumentsState();
}

final class ApplicationDocumentsInitial extends ApplicationDocumentsState {
  const ApplicationDocumentsInitial();
}

final class ApplicationDocumentsLoading extends ApplicationDocumentsState {
  const ApplicationDocumentsLoading();
}

final class ApplicationDocumentsFailure extends ApplicationDocumentsState {
  const ApplicationDocumentsFailure(this.failure);
  final Failure failure;
}

final class ApplicationDocumentUploaded extends ApplicationDocumentsState {
  const ApplicationDocumentUploaded();
}

final class ApplicationDocumentDownloaded extends ApplicationDocumentsState {
  const ApplicationDocumentDownloaded(this.file);
  final ApplicationFile file;
}
