import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import '../../../../core/domain/entities/failures.dart';
import '../entities/calculator_programme.dart';
import '../entities/calculator_household.dart';
import '../entities/calculator_estimate.dart';
import '../entities/calculator_applicant.dart';

abstract interface class CalculatorRepository {
  Future<Either<Failure, Uint8List>> exportPdf(
    CalculatorEstimateRequest request, {
    required Map<String, int> selectedTypes,
    required String language,
  });
  Future<Either<Failure, CalculatorEstimateOutcome>> getEstimate(
    CalculatorEstimateRequest request,
  );
  Future<Either<Failure, CalculatorHouseholdOptions>> getHouseholdOptions(
    String programmeId,
  );
  Future<Either<Failure, CalculatorCatalogue>> getCatalogue();
  Future<Either<Failure, CalculatorApplicantOptions>> getApplicantOptions(
    String programmeId,
  );
}
