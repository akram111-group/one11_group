import 'package:dartz/dartz.dart';
import 'package:one11_group/features/visa/domain/entities/visa_requirements.dart';
import 'package:one11_group/features/visa/data/datasources/local/visa_requirements_design_content.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/visa/data/datasources/local/visa_design_content.dart';
import 'package:one11_group/features/visa/domain/entities/visa_selection.dart';
import 'package:one11_group/features/visa/domain/repositories/visa_repository.dart';

class VisaFixture implements VisaRepository {
  VisaOptions options = VisaDesignContent().read();
  Failure? failure;
  Failure? requirementsFailure;
  VisaRequirementsOutcome? requirements;
  VisaCheckRequest? lastRequest;
  @override
  Future<Either<Failure, VisaRequirementsOutcome>> getRequirements(
    VisaCheckRequest request,
  ) async {
    lastRequest = request;
    return requirementsFailure == null
        ? Right(requirements ?? VisaRequirementsDesignContent.read(request))
        : Left(requirementsFailure!);
  }

  @override
  Future<Either<Failure, VisaOptions>> getOptions() async =>
      failure == null ? Right(options) : Left(failure!);
}
