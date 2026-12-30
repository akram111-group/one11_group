part of 'application_actions_bloc.dart';

sealed class ApplicationActionsEvent {
  const ApplicationActionsEvent(this.id);
  final String id;
}

final class ApplicationDeletionRequested extends ApplicationActionsEvent {
  const ApplicationDeletionRequested(super.id);
}

final class ApplicationExportRequested extends ApplicationActionsEvent {
  const ApplicationExportRequested(super.id, this.format);
  final ApplicationExport format;
}

final class AttachmentDownloadRequested extends ApplicationActionsEvent {
  const AttachmentDownloadRequested(super.id, this.task);
  final ApplicationTask task;
}

final class ApplicationLinkSubmitted extends ApplicationActionsEvent {
  const ApplicationLinkSubmitted(super.id, this.document, this.link);
  final ApplicationDocument document;
  final String link;
}

final class DeliverySubmitted extends ApplicationActionsEvent {
  const DeliverySubmitted(
    super.id,
    this.target, {
    required this.courier,
    required this.tracking,
    required this.documentType,
  });
  final DeliveryTarget target;
  final String courier, tracking, documentType;
}

final class TrackingRequested extends ApplicationActionsEvent {
  const TrackingRequested(super.id, this.target);
  final DeliveryTarget target;
}
