part of 'save_box_bloc.dart';

class SaveBoxContent {
  const SaveBoxContent({this.unlocked = false, this.files = const []});
  final bool unlocked;
  final List<SaveBoxFile> files;
}

sealed class SaveBoxState {
  const SaveBoxState([this.data]);

  final SaveBoxContent? data;
  Failure? get failure => null;
}

final class SaveBoxInitial extends SaveBoxState {
  const SaveBoxInitial();
}

final class SaveBoxResetEmailSent extends SaveBoxState {
  const SaveBoxResetEmailSent();
}

final class SaveBoxResetBlocked extends SaveBoxState {
  const SaveBoxResetBlocked(this.confirmation);
  final DeviceConfirmation confirmation;
}

final class SaveBoxLoading extends SaveBoxState {
  const SaveBoxLoading([super.data]);
}

final class SaveBoxSuccessful extends SaveBoxState {
  const SaveBoxSuccessful(SaveBoxContent super.data);
}

final class SaveBoxFailure extends SaveBoxState {
  const SaveBoxFailure(this.failure, [super.data]);

  @override
  final Failure failure;
}

/// One-shot platform handoff. The next state retains only file metadata.
final class SaveBoxFileReady extends SaveBoxState {
  const SaveBoxFileReady(
    SaveBoxContent super.data,
    this.file,
    this.action,
    this.bytes,
  );
  final SaveBoxFile file;
  final SaveBoxAction action;
  final Uint8List bytes;
}
