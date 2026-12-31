import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_estimate.dart';
import 'package:one11_group/features/calculator/data/datasources/local/calculator_estimate_design_content.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_household.dart';
import 'package:one11_group/features/calculator/data/datasources/local/calculator_household_design_content.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_applicant.dart';
import 'package:one11_group/features/calculator/data/datasources/local/calculator_applicant_design_content.dart';
import 'package:one11_group/core/domain/entities/failures.dart';
import 'package:one11_group/features/calculator/data/datasources/local/calculator_design_content.dart';
import 'package:one11_group/features/calculator/domain/entities/calculator_programme.dart';
import 'package:one11_group/features/calculator/domain/repositories/calculator_repository.dart';

class CalculatorFixture implements CalculatorRepository {
  CalculatorCatalogue catalogue = CalculatorDesignContent().read();
  Failure? failure;
  int loads = 0;
  CalculatorEstimateOutcome? estimateOutcome;
  Failure? estimateFailure;
  CalculatorEstimateRequest? lastEstimateRequest;
  @override
  Future<Either<Failure, Uint8List>> exportPdf(
    CalculatorEstimateRequest request, {
    required Map<String, int> selectedTypes,
    required String language,
  }) async => const Left(ServerFailure(errorCode: ServerErrorCode.invalidData));

  @override
  Future<Either<Failure, CalculatorEstimateOutcome>> getEstimate(
    CalculatorEstimateRequest request,
  ) async {
    lastEstimateRequest = request;
    return estimateFailure == null
        ? Right(
            estimateOutcome ?? CalculatorEstimateDesignContent.read(request),
          )
        : Left(estimateFailure!);
  }

  CalculatorHouseholdOptions householdOptions =
      CalculatorHouseholdDesignContent.read();
  Failure? householdFailure;
  @override
  Future<Either<Failure, CalculatorHouseholdOptions>> getHouseholdOptions(
    String programmeId,
  ) async => householdFailure == null
      ? Right(householdOptions)
      : Left(householdFailure!);
  CalculatorApplicantOptions applicantOptions =
      CalculatorApplicantDesignContent.read();
  Failure? applicantFailure;
  @override
  Future<Either<Failure, CalculatorApplicantOptions>> getApplicantOptions(
    String programmeId,
  ) async => applicantFailure == null
      ? Right(applicantOptions)
      : Left(applicantFailure!);
  @override
  Future<Either<Failure, CalculatorCatalogue>> getCatalogue() async {
    loads++;
    return failure == null ? Right(catalogue) : Left(failure!);
  }
}
