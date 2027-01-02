part of 'application_submission_bloc.dart';

sealed class ApplicationSubmissionEvent {
  const ApplicationSubmissionEvent();
}

final class ApplicationSubmissionRequested extends ApplicationSubmissionEvent {
  const ApplicationSubmissionRequested({
    required this.draft,
    required this.files,
    this.family,
  });
  final ApplicationDraft draft;
  final List<ApplicationFile> files;
  final List<FamilyMemberDraft>? family;
}
