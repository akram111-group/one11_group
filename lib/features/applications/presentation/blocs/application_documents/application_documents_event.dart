part of 'application_documents_bloc.dart';

sealed class ApplicationDocumentsEvent {
  const ApplicationDocumentsEvent();
}

final class ApplicationDocumentDownloadRequested
    extends ApplicationDocumentsEvent {
  const ApplicationDocumentDownloadRequested({
    required this.applicationId,
    required this.document,
  });
  final String applicationId;
  final ApplicationDocument document;
}

final class ApplicationDocumentUploadRequested
    extends ApplicationDocumentsEvent {
  const ApplicationDocumentUploadRequested({
    required this.applicationId,
    required this.file,
    this.document,
    this.task,
  });
  final String applicationId;
  final ApplicationFile file;
  final ApplicationDocument? document;
  final ApplicationTask? task;
}

final class ApplicationDocumentReleased extends ApplicationDocumentsEvent {
  const ApplicationDocumentReleased();
}
