part of 'save_box_bloc.dart';

sealed class SaveBoxEvent {}

final class SaveBoxOpenRequested extends SaveBoxEvent {
  SaveBoxOpenRequested(this.pin);
  final String pin;
}

final class SaveBoxUploadRequested extends SaveBoxEvent {
  SaveBoxUploadRequested(this.file);
  final PlatformFile file;
}

final class SaveBoxDeleteRequested extends SaveBoxEvent {
  SaveBoxDeleteRequested(this.id);
  final int id;
}

final class SaveBoxPinResetRequested extends SaveBoxEvent {
  SaveBoxPinResetRequested({
    required this.reason,
    required this.sessionRevision,
  });
  final String reason;
  final int sessionRevision;
}

final class SaveBoxLocked extends SaveBoxEvent {}

enum SaveBoxAction { view, download, share }

final class SaveBoxFileRequested extends SaveBoxEvent {
  SaveBoxFileRequested(this.id, this.action);
  final int id;
  final SaveBoxAction action;
}
