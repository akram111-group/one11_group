import 'package:dartz/dartz.dart';
import 'package:injectable/injectable.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/visa_selection.dart';
import '../../domain/repositories/visa_repository.dart';
import '../datasources/local/visa_design_content.dart';
import '../datasources/local/visa_requirements_design_content.dart';
import '../../domain/entities/visa_requirements.dart';

@LazySingleton(as: VisaRepository)
class DesignVisaRepository implements VisaRepository {
  DesignVisaRepository(this._content);
  final VisaDesignContent _content;
  @override
  Future<Either<Failure, VisaRequirementsOutcome>> getRequirements(
    VisaCheckRequest request,
  ) async => Right(VisaRequirementsDesignContent.read(request));
  @override
  Future<Either<Failure, VisaOptions>> getOptions() async =>
      Right(_content.read());
}
