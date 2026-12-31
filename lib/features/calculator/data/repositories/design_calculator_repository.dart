import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../../domain/entities/calculator_programme.dart';
import '../../domain/repositories/calculator_repository.dart';
import '../datasources/local/calculator_design_content.dart';
import '../datasources/local/calculator_estimate_design_content.dart';
import '../../domain/entities/calculator_estimate.dart';
import '../datasources/local/calculator_household_design_content.dart';
import '../../domain/entities/calculator_household.dart';
import '../datasources/local/calculator_applicant_design_content.dart';
import '../../domain/entities/calculator_applicant.dart';

class DesignCalculatorRepository implements CalculatorRepository {
  DesignCalculatorRepository(this._content);
  final CalculatorDesignContent _content;
  @override
  Future<Either<Failure, Uint8List>> exportPdf(
    CalculatorEstimateRequest request, {
    required Map<String, int> selectedTypes,
    required String language,
  }) async => const Left(ServerFailure(errorCode: ServerErrorCode.invalidData));

  @override
  Future<Either<Failure, CalculatorEstimateOutcome>> getEstimate(
    CalculatorEstimateRequest request,
  ) async => Right(CalculatorEstimateDesignContent.read(request));
  @override
  Future<Either<Failure, CalculatorHouseholdOptions>> getHouseholdOptions(
    String programmeId,
  ) async => Right(CalculatorHouseholdDesignContent.read());
  @override
  Future<Either<Failure, CalculatorCatalogue>> getCatalogue() async =>
      Right(_content.read());
  @override
  Future<Either<Failure, CalculatorApplicantOptions>> getApplicantOptions(
    String programmeId,
  ) async => Right(CalculatorApplicantDesignContent.read());
}
