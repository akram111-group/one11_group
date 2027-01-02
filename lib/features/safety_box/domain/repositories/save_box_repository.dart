import 'dart:typed_data';
import 'package:dartz/dartz.dart';
import 'package:file_picker/file_picker.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../../account/domain/entities/safety_box_pin.dart';
import '../entities/save_box_file.dart';

abstract class SaveBoxRepository {
  Future<Either<Failure, List<SaveBoxFile>>> open(SafetyBoxPin pin);
  Future<Either<Failure, List<SaveBoxFile>>> upload(PlatformFile file);
  Future<Either<Failure, List<SaveBoxFile>>> delete(int id);
  Future<Either<Failure, Unit>> requestPinReset();
  Future<Either<Failure, Uint8List>> download(int id);
  void lock();
}
