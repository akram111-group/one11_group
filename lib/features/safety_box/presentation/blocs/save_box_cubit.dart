import 'package:injectable/injectable.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../core/presentation/blocs/request/request_cubit.dart';
import '../../../account/domain/entities/safety_box_pin.dart';
import '../../domain/entities/save_box_file.dart';
import '../../domain/repositories/save_box_repository.dart';

class SaveBoxContent {
  const SaveBoxContent({this.unlocked = false, this.files = const []});
  final bool unlocked;
  final List<SaveBoxFile> files;
}

@injectable
class SaveBoxCubit extends RequestCubit<SaveBoxContent> {
  SaveBoxCubit(this.repository);
  final SaveBoxRepository repository;
  bool resettingPin = false;
  bool get busy => state.status == RequestStatus.loading;
  Future<void> open(String pin) async {
    if (isClosed || busy || !RegExp(r'^[0-9]{4}$').hasMatch(pin)) return;
    resettingPin = false;
    await run(
      () async => (await repository.open(
        SafetyBoxPin(pin),
      )).map((files) => SaveBoxContent(unlocked: true, files: files)),
    );
  }

  Future<void> upload(PlatformFile file) async {
    if (isClosed || busy || state.data?.unlocked != true) return;
    resettingPin = false;
    await run(
      () async => (await repository.upload(
        file,
      )).map((files) => SaveBoxContent(unlocked: true, files: files)),
    );
  }

  Future<void> delete(int id) async {
    if (isClosed || busy || state.data?.unlocked != true) return;
    resettingPin = false;
    await run(
      () async => (await repository.delete(
        id,
      )).map((files) => SaveBoxContent(unlocked: true, files: files)),
    );
  }

  Future<void> requestPinReset() async {
    if (isClosed || busy) return;
    resettingPin = true;
    final previous = state.data ?? const SaveBoxContent();
    await run(
      () async => (await repository.requestPinReset()).map((_) => previous),
    );
  }

  void lock() {
    repository.lock();
    reset();
  }

  @override
  Future<void> close() {
    repository.lock();
    return super.close();
  }
}
