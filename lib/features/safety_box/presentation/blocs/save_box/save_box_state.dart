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
