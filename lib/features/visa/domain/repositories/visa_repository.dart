import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/visa_selection.dart';
import '../entities/visa_requirements.dart';

abstract interface class VisaRepository {
  Future<Either<Failure, VisaRequirementsOutcome>> getRequirements(
    VisaCheckRequest request,
  );
  Future<Either<Failure, VisaOptions>> getOptions();
}
